# nlx

nlx turns a clean Ubuntu 26.04 LTS server into a shared network lab server for one team.
It installs [netlab](https://netlab.tools/), [containerlab](https://containerlab.dev/),
Docker, [vrnetlab](https://github.com/srl-labs/vrnetlab), and one shared `uv` and Python.
It does not install Vagrant or libvirt.

## Install

```bash
curl -fsSLO https://raw.githubusercontent.com/robert-patrick-texas/nlx/main/nlx
sudo bash nlx setup --user alice --user bob
sudo nlx test
```

Setup takes about a minute. Run it again at any time: it repairs what is missing and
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
| `nlx check` | Say what is wrong and how to fix it |
| `sudo nlx test` | Start a small lab, pass traffic, stop it |

**After the server restarts,** labs do not come back whole. `nlx check` lists them. In the
folder of each one, run `netlab down --cleanup`, then `netlab up`.

## Add a router image

Your team supplies the vendor's image file and the license to use it. For a Catalyst 8000V:

```bash
cd /srv/nlx/vrnetlab/cisco/c8000v
cp ~/c8000v-universalk9_16G_serial.17.18.02.qcow2 .
make
docker images | grep vrnetlab
sudo netlab defaults --system --yes devices.cat8000v.clab.image=vrnetlab/cisco_c8000v:17.18.02
```

The last line matters: netlab looks for one exact version of each image. Router images
that are virtual machines need `/dev/kvm`. On a virtual server, turn on nested
virtualization.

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
- One user started a lab, and another stopped it. Two users started labs together.
- Labs with Linux, FRRouting, Nokia SR Linux, and a MikroTik router built with vrnetlab.

Not tested yet:

- Cisco images, and the Catalyst 8000V steps above.
- A physical server, and a lab connected to real equipment.
- SSH after a restart of the server.
- A server behind a proxy, and a move from one version of nlx to the next.

Not built yet: a command to remove a user, and a command to uninstall.

[`docs/SETUP-STEPS.md`](docs/SETUP-STEPS.md) lists each setup step and its reason.
