# nlx

nlx turns a clean Ubuntu 26.04 LTS server into a shared network lab server for one team.
It installs [netlab](https://netlab.tools/), [containerlab](https://containerlab.dev/),
Docker, [vrnetlab](https://github.com/srl-labs/vrnetlab), and one shared `uv` and Python.
It does not install Vagrant or libvirt.

## Documents

- [Cookbook](COOKBOOK.md): complete labs to copy and run.
- [Setup steps](docs/SETUP-STEPS.md): what setup does, and why.
- [Releases](https://github.com/robert-patrick-texas/nlx/releases): what is new in each version.
- [Website](https://robert-patrick-texas.github.io/nlx/): these documents as web pages.

## Install

```bash
curl -fsSLO https://github.com/robert-patrick-texas/nlx/releases/latest/download/nlx
sudo bash nlx setup --user alice --user bob
sudo nlx test
```

Setup takes some minutes, and says how long at the end. Run it again at any time: it repairs what is missing and
leaves the rest alone. Log out and in once before you start a lab.

**Choose the lab addresses first.** Labs and Docker use `172.30.0.0/15`. If your network
uses any of it, give setup another block: `--range 10.200.0.0/15`.

## Use

Each lab is a folder in `/srv/nlx/labs`. Everyone in the `netops` group can start, change
and stop every lab.

```bash
mkdir /srv/nlx/labs/demo && cd /srv/nlx/labs/demo
nano topology.yml
netlab up
netlab connect r1
netlab status --all          # every lab on the server
netlab down --cleanup
```

| Command | What it does |
|---|---|
| `sudo nlx setup` | Install, repair or update |
| `sudo nlx add-user NAME` | Let a person use the labs |
| `sudo nlx remove-user NAME` | Take the labs away from a person |
| `nlx check` | Say what is wrong and how to fix it |
| `sudo nlx test` | Start a small lab, pass traffic, stop it |
| `sudo nlx update` | Get the newest release, show what changes, ask, and run its setup |
| `nlx time` | Start the lab in this folder and measure how long it takes |
| `nlx time --list` | Show all measured starts |
| `sudo nlx uninstall` | Remove the software, keep the labs, images and settings |

**After the server restarts,** labs do not come back whole. `nlx check` lists them. In the
folder of each one, run `netlab down --cleanup`, then `netlab up`.

## Measure a start

`netlab up` can report success before a lab passes traffic. `nlx time` measures both moments:

```bash
cd /srv/nlx/labs/demo
netlab down --cleanup
nlx time
```

The lab file says what "works" means, in its own tests. This one waits for an OSPF neighbor:

```yaml
validate:
  ospf:
    description: r1 has an OSPF neighbor
    nodes: [ r1 ]
    devices: [ frr ]
    exec: vtysh -c "show ip ospf neighbor"
    valid: stdout.count('Full') == 1
```

- **While it waits,** it shows which test fails. It gives up after 90 minutes.
- **`nlx time --list`** shows every measured start on this server: the lab, both times, how many
  other labs ran, and the devices. Other labs make a start slower, so compare like with like.
- **The netlab documents** explain [more tests](https://netlab.tools/topology/validate/).

## Update

```bash
sudo nlx update
```

It shows the installed and the newest version, and asks before it changes anything. Stop all
labs first if Docker, containerlab or netlab has to change: setup refuses while a lab runs.
Your settings in `/etc/netlab/defaults.yml` stay as they are.

The update installs the newest [release](https://github.com/robert-patrick-texas/nlx/releases)
and runs it as root. There is no command to go back to an older version. Version 0.1.0 has no `update`: run the install commands above
once more.

## Remove a person

```bash
sudo nlx remove-user alice
```

This takes away the groups `netops`, `docker` and `clab_admins`, and with them `sudo` without a
password. The account, its files and the labs stay. A person who is logged in keeps the old
rights until logout; the command tells you how to end that at once.

## Uninstall

```bash
sudo nlx uninstall
```

It lists what is removed and what is kept, and asks you to type `yes`.

- **Removed:** nlx, netlab, Ansible, containerlab, uv, the shared Python, Docker, and the `sudo`
  rule of the `netops` group.
- **Kept:** the labs and router files in `/srv/nlx`, Docker's images, your settings, and the
  accounts. Setup brings everything back. At the end you see the commands that delete these too.
- **It refuses** while a lab is started, and when you would lose your own `sudo`. Docker stays
  when it has containers that are not labs.

## Add a router image

Your team supplies the vendor's image file and the license to use it. Router images that
are virtual machines need `/dev/kvm`. On a virtual server, turn on nested virtualization.

### Catalyst 8000V

```bash
cd /srv/nlx/vrnetlab/cisco/c8000v
cp ~/c8000v-universalk9_16G_serial.17.18.05.qcow2 .
make IMAGE=c8000v-universalk9_16G_serial.17.18.05.qcow2 docker-build
rm c8000v-universalk9_16G_serial.17.18.05.qcow2
sudo netlab defaults --system --yes devices.cat8000v.clab.image=vrnetlab/cisco_c8000v:17.18.05
sudo netlab defaults --system --yes devices.cat8000v.clab.node.env.QEMU_SMP=2
sudo netlab defaults --system --yes devices.cat8000v.clab.group_vars.netlab_config_mode=startup
```

- **Name the file, as above.** `make` alone builds three variants of each image, and netlab
  needs one. The build starts the router once, so it can take a while.
- **The image line:** netlab looks for one exact version of each image. To use another
  version for one router, set `image` on that node.
- **The `QEMU_SMP` line** gives each router two processors. With one, the start took
  several times as long in our test.
- **The `startup` line** gives the router its configuration while it boots. Without it,
  netlab turns on LLDP over SSH. That resets the router's management port and can break
  the session. netlab calls this mode experimental, and it does not report errors in the
  configuration.
- **Memory:** each router takes 4 GB.

### Catalyst 9000V

```bash
cd /srv/nlx/vrnetlab/cisco/cat9kv
cp ~/cat9kv_prd.26.02.01.qcow2 .
make IMAGE=cat9kv_prd.26.02.01.qcow2 docker-build
rm cat9kv_prd.26.02.01.qcow2
```

netlab has no Catalyst 9000V of its own. Add this once to the end of
`/etc/netlab/defaults.yml`, then use `device: cat9kv` in a lab:

```yaml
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
```

- **Memory:** each switch takes 18 GB.
- **Ports:** 8 ports can carry traffic, `GigabitEthernet1/0/1` to `1/0/8`. They come up
  minutes after `netlab up` reports success.

### Processor load

A running 8000V keeps about one processor core busy, and a 9000V about two, even with no
traffic. This is normal. The software that forwards packets looks for new ones all the time
([Cisco explains it for the 8000V](https://www.cisco.com/c/en/us/support/docs/routers/catalyst-8000v-edge-software/225805-configure-and-troubleshoot-catalyst.html)).

- **Plan for it:** a lab with three 8000Vs and one 9000V kept five cores busy on a physical
  server. That puts the 9000V at about two. The start takes more.
- **See it:** `docker stats --no-stream` shows each device. 100% is one core.
- **Stop labs that nobody uses.** `nlx check` lists them and who started each one.

### Slow starts

netlab stops waiting for a router after 10 minutes. If yours needs longer, add this to the
lab's `topology.yml`:

```yaml
defaults.providers.clab.healthy_timeout: 2700
```

## Before you trust it

- **Every lab user can become root.** Docker access alone allows that, and setup also
  gives the `netops` group `sudo` without a password. Use the server for labs only.
- **Other computers can reach the lab devices** if they have a route to the lab addresses.
  Many images use `admin` / `admin`. A `ufw` rule does not block this.
- **Nothing is backed up.** Copy `/srv/nlx/labs` and `/etc/netlab` to another server.

## Status

Tested on 2026-12-29 on a clean Ubuntu 26.04 virtual machine:

- Setup, a second setup that changed nothing, and a setup that was killed halfway and
  then run again.
- `nlx update` from older versions of Docker, containerlab, uv and netlab.
- `nlx time` with small labs and with the first recipe in the cookbook.
- `nlx remove-user`, and `nlx uninstall` with a new setup after it: labs, images and settings
  were all still there.
- One user started a lab, and another stopped it. Two users started labs together.
- Labs with Linux, FRRouting, Nokia SR Linux, and a MikroTik router built with vrnetlab.
- Catalyst 8000V 17.18.05 and 26.02.02, routing to each other with OSPF over IPv4 and IPv6.
- Catalyst 9000V 26.02.01 in its standard mode (UADP), with a VLAN, and OSPF to FRRouting.
- The first recipe in the [cookbook](COOKBOOK.md): three 8000V routers and a 9000V switch.

Tested on 2026-12-29 on a physical server: setup, `nlx test`, SSH after a restart, and the first
recipe in the cookbook.

Not tested yet:

- Cisco IOL, and the Catalyst 9000V in Q200 mode.
- A lab connected to real equipment.
- A server behind a proxy.
