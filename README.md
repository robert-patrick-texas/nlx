# nlx

nlx turns a clean Ubuntu 26.04 LTS server into a shared network lab server for one team.
It installs [netlab](https://netlab.tools/), [containerlab](https://containerlab.dev/),
Docker, [vrnetlab](https://github.com/srl-labs/vrnetlab), and one shared `uv` and Python.
It does not install Vagrant or libvirt.

## Documents

- [Cookbook](COOKBOOK.md): complete labs to copy and run.
- [Device images](docs/IMAGES.md): what each image needs, and what nlx changes for it.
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
| `nlx images` | List the image files, and the images made from them |
| `sudo nlx images add` | Build the images that are new or changed |
| `nlx status` | Show the started labs, and the state and load of each device |
| `nlx time` | Start the lab in this folder and measure how long it takes |
| `nlx time --list` | Show all measured starts |
| `sudo nlx uninstall` | Remove the software, keep the labs, images and settings |

**After the server restarts,** labs do not come back whole. `nlx check` lists them. In the
folder of each one, run `netlab down --cleanup`, then `netlab up`.

## See what runs

```bash
nlx status
```

```text
Lab /srv/nlx/labs/demo, started by alice
  Device     State      Up                 CPU    Memory  Image
  r1         running    17 minutes          1%    0.5 GB  vrnetlab/cisco_iol:26.02.01
  r2         ready      17 minutes        102%    4.1 GB  vrnetlab/cisco_c8000v:26.02.02
  r3         not ready  17 minutes        199%   12.6 GB  vrnetlab/cisco_xrv9k:26.3.1
```

Below the labs it shows what they use together, and what is free on the server. 100% is one
processor core.

| State | Meaning |
|---|---|
| `ready` | The device has booted |
| `not ready` | The device still boots, or it failed. The command to see its log is at the end |
| `running` | The container runs. It does not report when its device has booted |
| `stopped` | The container does not run |

To follow a start, use `watch nlx status`.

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

Your team supplies the vendor's image files and the license to use them. Cisco's license for its
CML images covers use in CML only: ask Cisco before you use them here.

1. Copy the files into `/srv/nlx/images`. Single files, folders and Cisco's CML `refplat` ISO all
   work.
2. See what nlx makes of them. This changes nothing:

   ```bash
   nlx images
   ```

3. Build the images that are new or changed:

   ```bash
   sudo nlx images add
   ```

To use another folder, name it: `sudo nlx images add /lab-files`. Only root can look inside an ISO,
so for a list of its files use `sudo nlx images`.

| State | Meaning |
|---|---|
| `new` | There is no image from this file yet |
| `changed` | The file is not the one that the image came from |
| `ready` | Labs can use the image |
| `unknown` | nlx does not know this file, and leaves it alone |

**You can delete a file when its image is `ready`.** The image holds its own copy. But keep the
file somewhere: `docker image prune -a` deletes each image that no lab uses at that moment, and
then you need the file again.

[Device images](docs/IMAGES.md) lists each image that nlx knows: its name in a lab file, the
processors and memory it needs, and what nlx changes for it.

- **Keep the vendor's file name.** nlx reads the version from it.
- **The version that labs use:** the first `add` sets the newest one. A version that you add later
  changes nothing. To use it for one device, set `image` on that node. To use it in every lab:

  ```bash
  sudo netlab defaults --system --yes devices.cat8000v.clab.image=vrnetlab/cisco_c8000v:26.02.02
  ```

- **Images that you built by hand** with vrnetlab stay, and so do your settings.
- **Virtual machines:** all but `iol`, `ioll2`, `iosxr`, `trex` and `routem` need `/dev/kvm`. On a
  virtual server, turn on nested virtualization.
- **Disk:** a build needs up to five times the size of the file for a while.
- **Time:** the build starts an 8000V and a CSR once, so these two take some minutes.

### Processor load

A running 8000V keeps about one processor core busy, and a 9000V about two, even with no
traffic. This is normal. The software that forwards packets looks for new ones all the time
([Cisco explains it for the 8000V](https://www.cisco.com/c/en/us/support/docs/routers/catalyst-8000v-edge-software/225805-configure-and-troubleshoot-catalyst.html)).

- **Plan for it:** a lab with three 8000Vs and one 9000V kept five cores busy on a physical
  server. That puts the 9000V at about two. The start takes more.
- **See it:** `nlx status` shows each device. 100% is one core.
- **Stop labs that nobody uses.** `nlx status` lists them and who started each one.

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

Tested on 2026-12-30 on the virtual machine:

- `nlx images` with a folder and with Cisco's CML `refplat` ISO of 2026-11-13: new, changed,
  deleted, damaged and unknown files. Images that were built by hand stayed as they were.
- A lab with an IOL router, an IOL switch and IOS XRd, with OSPF. It worked after 1m11s. The
  files of its images were deleted before the start.
- `nlx status` with two labs, a device that still booted and a device that was stopped.
- A lab with TRex, which sent traffic through an IOL router and got it back, and `routem`, which gave
  that router 100 BGP routes.
- An ASAv: netlab configured it after a restart by hand. The image where nlx adds that restart took
  an SSH login at the first try.

Tested on 2026-12-30 on a physical server: `nlx images` with the full list, and a lab where an IOL
router had five OSPF neighbors: IOSv, IOSvL2, CSR 1000v, IOS XRv 9000 and Nexus 9300v.

Not tested yet:

- Traffic through an ASAv.
- The Catalyst 9000V in Q200 mode.
- A lab connected to real equipment.
- A server behind a proxy.
