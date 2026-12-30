# nlx cookbook

Complete labs to copy and run. Each recipe assumes a server where `sudo nlx setup` is done
and `nlx check` shows no `FAIL`. The [README](README.md) explains the settings.

## Three Catalyst 8000V routers and a Catalyst 9000V switch

Three routers, each with its own routed link to one switch. OSPF connects them all. Two
routers run IOS XE 26.02.02 and one runs 17.18.05.

Tested on 2026-12-29 on a physical server, with pings, OSPF and LLDP. The lab worked there after
9 minutes. See [How long it takes](#how-long-it-takes).

```text
 r1 (26.02.02) ---- Gi1/0/1 +----+
 r2 (26.02.02) ---- Gi1/0/2 | sw | Catalyst 9000V 26.02.01
 r3 (17.18.05) ---- Gi1/0/3 +----+
```

| Device | Loopback | Link to the switch |
|---|---|---|
| sw | 10.0.0.1 | |
| r1 | 10.0.0.2 | 10.1.0.0/30 |
| r2 | 10.0.0.3 | 10.1.0.4/30 |
| r3 | 10.0.0.4 | 10.1.0.8/30 |

**You need:**

- 30 GB of free memory, 10 processors, about 40 GB of free disk, and KVM (`nlx check` shows
  it).
- Five of those processors for as long as the lab runs, even with no traffic. The
  [README](README.md#processor-load) says why.
- The three image files from Cisco, and a license that allows this use.

### 1. Build the images

Do this once for each server. Set `IMAGES` to the folder that holds your files.

```bash
IMAGES=~/images

cd /srv/nlx/vrnetlab/cisco/c8000v
ln -s $IMAGES/c8000v-universalk9_16G_serial.17.18.05.qcow2 .
ln -s $IMAGES/c8000v-universalk9_16G_serial.26.02.02.qcow2 .
make IMAGE=c8000v-universalk9_16G_serial.17.18.05.qcow2 docker-build
make IMAGE=c8000v-universalk9_16G_serial.26.02.02.qcow2 docker-build

cd /srv/nlx/vrnetlab/cisco/cat9kv
ln -s $IMAGES/cat9kv_prd.26.02.01.qcow2 .
make IMAGE=cat9kv_prd.26.02.01.qcow2 docker-build

docker images | grep cisco_
```

### 2. Add the settings

Do this once for each server. Skip the first command if `grep cat9kv
/etc/netlab/defaults.yml` already shows the switch.

```bash
sudo tee -a /etc/netlab/defaults.yml >/dev/null <<'EOF'

devices.cat9kv:
  description: Cisco Catalyst 9000V
  parent: ioll2
  interface_name: GigabitEthernet1/0/{ifindex}
  mgmt_if: GigabitEthernet0/0
  clab:
    image: vrnetlab/cisco_cat9kv:26.02.01
    interface.name: eth{ifindex}
    features.initial.healthcheck: true
    group_vars.netlab_device_type: ioll2
    node:
      kind: cisco_cat9kv
      type:
      config_templates:
      env:
        CLAB_MGMT_PASSTHROUGH: "true"
EOF

sudo netlab defaults --system --yes devices.cat8000v.clab.image=vrnetlab/cisco_c8000v:17.18.05
sudo netlab defaults --system --yes devices.cat8000v.clab.node.env.QEMU_SMP=2
sudo netlab defaults --system --yes devices.cat8000v.clab.group_vars.netlab_config_mode=startup
```

These settings are for the device type, so they cover every 8000V version. `QEMU_SMP=2`
gives each router two processors.

### 3. Start the lab

```bash
mkdir /srv/nlx/labs/cisco && cd /srv/nlx/labs/cisco
cat > topology.yml <<'EOF'
defaults.providers.clab.healthy_timeout: 2700

module: [ ospf ]

nodes:
  sw: { device: cat9kv }
  r1: { device: cat8000v, image: "vrnetlab/cisco_c8000v:26.02.02" }
  r2: { device: cat8000v, image: "vrnetlab/cisco_c8000v:26.02.02" }
  r3: { device: cat8000v, image: "vrnetlab/cisco_c8000v:17.18.05" }

links: [ r1-sw, r2-sw, r3-sw ]

validate:
  ospf:
    description: The switch has three OSPF neighbors
    nodes: [ sw ]
    devices: [ cat9kv ]
    exec: show ip ospf neighbor
    valid: stdout.count('FULL') == 3
  ping:
    description: r1 and r2 reach r3 through the switch
    nodes: [ r1, r2 ]
    devices: [ cat8000v ]
    exec: ping 10.0.0.4 source Loopback0
    valid: "'!!!!' in stdout"
EOF
nlx time
```

`nlx time` runs `netlab up`, then waits until the lab passes the tests in the section
`validate`, and records how long both took. Plain `netlab up` starts the lab too.

At the end it prints this. The times are from the physical server below:

```text
Waiting until the lab passes its own tests
  4m35s  [FAIL] ...
  8m35s  [FAIL] ...

netlab up:       4m12s
The lab works:   8m44s
```

**A `[FAIL]` line here is normal.** It names the test that the lab does not pass yet, and a new
line appears when that changes. `nlx time` keeps waiting until every test passes. It also shows
how long each Cisco device took to boot.

### 4. Check it

```bash
netlab validate
netlab connect sw --show ip ospf neighbor
```

The switch shows three neighbors, all `FULL`. If the list is empty, wait: the switch's ports
come up some minutes after `netlab up` reports success. Pings through the switch can fail for
a few minutes more.

Then open a router and reach another one through the switch:

```bash
netlab connect r1
```

```text
r1# ping 10.0.0.4 source Loopback0
```

### 5. Stop it

```bash
cd /srv/nlx/labs/cisco && netlab down --cleanup
```

The lab file stays. Start the lab again with `netlab up`.

This discards what you changed on a device by hand. To keep a copy of the configurations, run
this before you stop the lab:

```bash
netlab collect -o saved
```

Name a folder, as above. Without a name they go into `config`, which `netlab down --cleanup`
deletes.

### How long it takes

| Server | `netlab up` | The lab works |
|---|---|---|
| Cisco UCS C220 M4, two Xeon E5-2690 at 2.6 GHz, 256 GB of memory | 4m12s | 8m44s |
| Example nested virtualization on slow VM (16 processors, 40 GB of memory) | 21m34s | 59m13s |

Wait for the second time, not the first. Between the two, the switch's ports are not up yet.

`nlx time --list` shows every start that was measured on your server, so you can compare labs.
This line is from the slow VM:

```text
Started           Lab              netlab up  Works      Other labs  Devices
2026-12-29 23:00  cisco            21m34s     59m13s     0           3 cisco_c8000v, 1 cisco_cat9kv
```
