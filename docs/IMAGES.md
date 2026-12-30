# Device images

What each image needs, what works, and what nlx changes so that netlab can run it. To add
images, see [Add a router image](../README.md#add-a-router-image).

Every image runs as a Docker container. In most of them the container starts a virtual machine,
which needs `/dev/kvm`. IOL, IOS XRd, TRex and `routem` run without one, so they start faster and
use less memory.

| Device in the lab file | Image | Runs as | Processors | Memory | State |
|---|---|---|---|---|---|
| [`cat8000v`](#catalyst-8000v) | Catalyst 8000V router | Virtual machine | 2 | 4 GB | Works |
| [`cat9kv`](#catalyst-9000v) | Catalyst 9000V switch | Virtual machine | 4 | 18 GB | Works |
| [`iol`](#iol-router-and-iol-switch) | IOL router | Container | No limit | 0.5 GB | Works |
| [`ioll2`](#iol-router-and-iol-switch) | IOL switch | Container | No limit | 0.5 GB | Works |
| [`iosxr`](#ios-xrd) | IOS XRd router | Container | No limit | 3 GB | Works |
| [`trex`](#trex) | TRex traffic generator | Container | No limit | 0.2 GB | Works |
| [`routem`](#routem) | Linux with Cisco's `routem` | Container | No limit | Under 0.1 GB | Works |
| [`iosv`](#iosv-and-iosvl2) | IOSv router | Virtual machine | 1 | 0.5 GB | Works |
| [`iosvl2`](#iosv-and-iosvl2) | IOSv switch | Virtual machine | 1 | 0.8 GB | Works |
| [`xrv9k`](#ios-xrv-9000) | IOS XRv 9000 router | Virtual machine | 4 | 20 GB | Works |
| [`nxos`](#nexus-9300v) | Nexus 9300v switch | Virtual machine | 4 | 10 GB | Works |
| [`asav`](#asav) | ASAv firewall | Virtual machine | 1 | 2 GB | Configured |
| [`csr`](#csr-1000v) | CSR 1000v router | Virtual machine | 1 | 4 GB | Works |

**State** says how far our tests went, on 2026-12-29 and 2026-12-30:

- **Works:** a lab passed traffic or routes through it.
- **Configured:** netlab logged in and configured it. No lab has sent traffic through it yet.

**Processors and memory** are what a virtual machine gets at its start. For the containers, the
memory is what we measured. Some devices keep processors busy even with no traffic:

| Device | Busy with no traffic |
|---|---|
| Catalyst 8000V | About one processor core |
| Catalyst 9000V | About two |
| IOS XRd | About an eighth of one |
| IOL router or switch, TRex, `routem` | Almost nothing |

The others are not measured. The README says
[why the Catalysts stay busy](../README.md#processor-load).

To give one virtual machine more, set it on that device in the lab file:

```yaml
nodes:
  r1:
    device: cat8000v
    clab.env: { QEMU_SMP: 4, QEMU_MEMORY: 8192 }
```

`QEMU_SMP` is the number of processors, and `QEMU_MEMORY` is in MB.

## What nlx does for every image

- **It finds the version** in the vendor's file name, and gives it to vrnetlab. So keep the file
  name.
- **It builds in a temporary copy** of vrnetlab, and deletes the copy at the end.
- **It repairs vrnetlab in that copy.** vrnetlab waits for certain lines on the console of a virtual
  machine, and misses a line that arrives in two pieces. The device then boots, but never gets its
  configuration. This is chance, so it can hit one start and not the next.
- **It sets the image in netlab,** in `/etc/netlab/defaults.yml`. netlab looks for one exact
  version of each image, and seldom the one that you have. nlx does this only when no image is
  set for the device.
- **It remembers the file** (its size, time and SHA-256) in `/srv/nlx/state/images.txt`. That is how
  it sees a changed file.

The notes below list what nlx does beyond that.

## Catalyst 8000V

File: `c8000v-*.qcow2`. Tested with 17.18.05 and 26.02.02.

- **Two processors:** vrnetlab gives one. With one, the start took several times as long in our
  test.
- **Configuration at the start:** nlx sets netlab's `startup` mode, so the router gets its
  configuration while it boots. Without it, netlab turns on LLDP over SSH. That resets the router's
  management port and can break the session. netlab calls this mode experimental, and it does not
  report errors in the configuration.
- **One variant:** vrnetlab can also build a variant for Cisco's SD-WAN controller. nlx builds only
  the normal router.
- **The build starts the router once,** so it takes some minutes.

## Catalyst 9000V

File: `cat9kv*.qcow2`. Tested with 26.02.01.

- **A new device:** netlab does not have this switch. nlx adds it as `cat9kv`, with the
  configuration that netlab has for the IOL switch.
- **Management address:** nlx turns on `CLAB_MGMT_PASSTHROUGH`. Without it, Cisco's autoinstall
  wipes the address of the management port.
- **Ports:** 8 ports can carry traffic, `GigabitEthernet1/0/1` to `1/0/8`. They come up minutes
  after `netlab up` reports success.
- **UADP mode only:** the same file can also run in Q200 mode, with 12 GB of memory. That needs a
  settings file from Cisco's CML. nlx does not do this yet.

## IOL router and IOL switch

Files: `iol-xe-*.tar.gz` for the router, `ioll2-xe-*.tar.gz` for the switch. Tested with 26.02.01.

- **The lightest images.** Use them when you need many routers and only the control plane matters.
- **A new container:** Cisco's file is a container for CML. vrnetlab takes the IOL program and its
  license file out of it, and puts both in a small container that containerlab can run.
- **One image name for both:** the switch has `L2-` before its version, such as
  `vrnetlab/cisco_iol:L2-26.02.01`.

## IOS XRd

File: `ios-xrd-control-plane-*.tar.gz`. Tested with 26.3.1.

- **No build:** the file is a finished container, so Docker loads it as it is.
- **A kernel limit:** each XRd router needs 4000 inotify instances. Ubuntu allows 128, and XRd then
  stops at its start. `nlx setup` allows 64000, enough for 16 routers.
- **Control plane:** this is the XRd that runs routing protocols. It is not made for high traffic.

## IOSv and IOSvL2

Files: `vios-*.qcow2` for the router, `vios_l2-*.qcow2` for the switch. Tested with 15.9(3)M14
and the switch image of 2020-09-29.

- **Older software:** these run classic IOS 15. For new labs, IOL is lighter and newer.
- **The version:** vrnetlab cannot read it from the router's file name. nlx reads `159-3.m14` as
  `15.9.3.M14`.
- **No log messages on the console:** nlx turns them off (`no logging console`). A message in the middle
  of a line that vrnetlab types stopped the configuration for 15 minutes. `show logging` still
  has the messages.
- **Very slow on a virtual server:** these images interrupt the processor thousands of times a second.
  On our test server, itself a virtual machine, that made them too slow to use.
- **A warning is normal:** netlab says that it changes the SSH library for these devices.

## IOS XRv 9000

File: `xrv9k-*.qcow2`. Tested with 26.3.1.

- **A new device:** netlab runs only IOS XRd as a container. nlx adds the XRv 9000 as `xrv9k`, with
  the configuration that netlab has for IOS XRd.
- **A slow start:** each lab start is a first boot. On a physical server it took up to 10 minutes.
  vrnetlab says 20 minutes or more. Raise the time that netlab waits: see
  [Slow starts](../README.md#slow-starts).
- **More memory:** containerlab gives it 2 processors and 16 GB. With 16 GB, version 26.3.1 hangs two
  minutes after its start, and shows no error. nlx gives it 4 processors and 20 GB, as CML does.
- **When to use it:** to test its data plane. For routing protocols, IOS XRd is far lighter.

## Nexus 9300v

File: `nexus9300v*.qcow2`. Tested with 10.6(4)M.

- **The version:** vrnetlab cannot read it from Cisco's file name, so nlx does.
- **The image name:** netlab looks for `vrnetlab/vr-n9kv`, an old name. vrnetlab now builds
  `vrnetlab/cisco_n9kv`, and nlx sets that.

## ASAv

File: `asav*.qcow2`. Tested with 9.24(10)1.

- **One more restart:** since version 9.17, the ASA asks for a new password at the first login, and
  netlab cannot answer that. The ASA stops asking after a restart. So nlx makes vrnetlab restart the
  firewall once, after it saved the configuration. Each start takes some minutes longer.
- **Minimal support in netlab:** that is what netlab calls it. It was made for version 9.16.

## CSR 1000v

File: `csr1000v-*.qcow2`. Tested with 17.03.08a.

- **An older router:** the Catalyst 8000V replaces it. Use it to test against routers that still run
  it.
- **The version:** vrnetlab drops the letter at the end. nlx keeps it, so `17.03.08a` and `17.03.08`
  stay two images.
- **The image name:** netlab looks for `vrnetlab/vr-csr`, an old name. vrnetlab now builds
  `vrnetlab/cisco_csr1000v`, and nlx sets that.
- **The build starts the router once,** so it takes some minutes.

## TRex

File: `alpine-trex-*.qcow2`. Tested with 3.24.4, which holds TRex 3.08.

TRex sends test traffic and counts what comes back. It is no router, but it is in Cisco's CML ISO.

- **A container, not a virtual machine:** nlx copies the files out of Cisco's disk into a container.
  netlab then treats it as a Linux host, and sets its addresses and routes.
- **The command `trex`:** Cisco starts TRex with a script that only works in CML. nlx adds the
  command `trex`. It gives TRex the addresses of `eth1` and `eth2` and their neighbors, starts the
  server, and opens the console.
- **A repair:** the console in Cisco's image does not start, because the Python in it lacks the module
  `cgi`. nlx adds a replacement.
- **A first test, `lab.py`:** it sends UDP from one port to the other, through whatever is between
  them. It needs two links.
- **Not for speed tests:** it runs in software, with no special network card. In our test it sent 5,000
  packets a second on each port.

[An example](#an-example-with-trex-and-routem) is below.

## routem

File: `alpine-base-*.qcow2`. Tested with 3.24.4, which holds routem 2.1(8).

`routem` is Cisco's program that acts as a neighbor and sends many routes. It knows BGP, OSPF and
IS-IS. We tested BGP over IPv4.

- **A container, not a virtual machine:** as for TRex.
- **Its configuration** is a file that you write. Check it with `routem -c FILE`, and run it with
  `routem -f FILE`, without the space: `routem -fbgp.cfg`.
- **Other tools** in the same image: `iperf`, `tcpdump` and `traceroute`.

## An example with TRex and routem

One router. TRex sends traffic through it, and `routem` gives it 100 BGP routes. Make three files in
a new folder in `/srv/nlx/labs`.

`topology.yml`:

```yaml
nodes:
  r1: { device: iol, config: [ peer ] }
  t1: { device: trex }
  p1: { device: routem, clab.binds: { bgp.cfg: /root/bgp.cfg } }
links: [ r1-t1, r1-t1, r1-p1 ]
```

`peer.j2`, the BGP neighbor on the router:

```text
router bgp 65000
 neighbor 172.16.2.3 remote-as 65100
```

`bgp.cfg`, the configuration of `routem`:

```text
router bgp 65100
bgp_id 172.16.2.3
neighbor 172.16.2.1 remote-as 65000
neighbor 172.16.2.1 update-source 172.16.2.3
capability ipv4 unicast
capability refresh
network 1 100.64.0.0/24 100
aspath 1 65100
sendall
```

Start the lab with `netlab up`. Then send the routes, and leave this window open:

```bash
netlab connect p1 routem -f/root/bgp.cfg
```

In a second window, look at the router after half a minute. It shows 100 at the end of the line:

```bash
netlab connect r1 --show ip bgp summary
```

Send traffic for 10 seconds, 1,000 packets a second in each direction:

```bash
netlab connect t1 trex
```

```text
trex>start -f lab.py -p 0 1 -d 10
trex>stats -p
trex>quit
```

`opackets` is what each port sent, and `ipackets` is what came back. For more packets, add a rate, such
as `-m 5kpps`. TRex brings more tests in `/trex/trex_client/interactive/profiles/stl`.

## Images that nlx leaves alone

Cisco's CML ISO also holds four images that nlx lists as `unknown`. They are virtual machines made for
CML, and a lab here has a lighter way to do their work:

| Image in the ISO | Use this instead |
|---|---|
| Alpine desktop, Tiny Core server | `device: linux`, which starts a small container |
| Ubuntu | `device: linux` with `image: ubuntu:26.04`, or any other Docker image |
| WAN emulator | Delay and loss on a link: see below |

netlab can slow a link down by itself. This link has 50 ms of delay and loses 1% of the packets:

```yaml
links:
- r1:
  h1:
  tc.delay: 50ms
  tc.loss: 1
```

`netlab tc` changes these values while the lab runs.
