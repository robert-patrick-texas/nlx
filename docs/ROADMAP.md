# Roadmap

What is next comes first, then what is not done yet, then what is done. A checked box
is done. The decisions behind the steps are in [`DECISIONS.md`](DECISIONS.md).

**The goal:** a network operations team turns a new Ubuntu 26.04 LTS server into a shared
lab server with one command, then keeps it healthy with a few more. The labs run
virtual Cisco routers and Linux containers.

## Next

1. [ ] **Settle D-01 to D-08 and O-01 to O-04.** Then cut the specification to match.
2. [ ] **Finish the tests by hand** that the first build could not do (see Done):
   - an IOL router and a Catalyst 8000V each route between two Linux containers;
   - a lab reaches a device on the second network port, over IPv4 and IPv6;
   - a router redundancy address (HSRP or VRRP) answers through that port, or the limit
     is written down;
   - a restart of the server leaves SSH working;
   - all of it again on a physical server.
3. [ ] **`nlx setup`: say what will change and ask once** before it starts, and offer the
   lab port. Today setup asks nothing.
4. [ ] **`nlx remove-user NAME`.**
5. [ ] **`nlx image add FILE`:** recognize the Cisco file, build the image, start it once,
   and set it as netlab's default. netlab's built-in default is Catalyst 8000V
   17.16.01a, so any other version fails until this is set.
6. [ ] **`nlx uninstall`.**
7. [ ] **First release,** after steps 2 to 6 pass on a virtual machine and on a physical
   server.

## Defaults that setup picks

| Setting | Default | Setup asks only when |
|---|---|---|
| Management port | The port that carries the current SSH session. nlx never changes it. | Never |
| Lab port | None. Setup offers a port that has no address and is not in use. | Such a port exists |
| Lab management addresses | `172.30.0.0/16`, one /24 for each lab. netlab's own default is `192.168.ID.0/24`, which can match an office network and cut off SSH. | The server already has a route in that range |
| Lab folder | `/srv/nlx/labs`, writable by every lab user | Never |
| Lab users | The person who ran setup | Never |
| Container logs | 10 MB, 3 files for each container. Docker's own default has no limit. | Never |
| Memory sharing between identical routers (KSM) | On | Never |

## Not done yet

The specification does not cover these:

- [ ] Remove nlx and what it installed.
- [ ] Turn on memory sharing between identical routers (KSM).
- [ ] A server behind a proxy or a company certificate authority.
- [ ] A lab that someone forgot: show its age and memory. `nlx check` shows who started it.
- [ ] A backup of the lab files to another server.
- [ ] A Cisco switch image before the Catalyst 9000V.

## Done

On 2026-12-29, on a disposable Ubuntu 26.04 virtual machine:

- [x] **One server built by hand.** [`SETUP-STEPS.md`](SETUP-STEPS.md) has the steps. User
  A started a lab, and user B saw it and stopped it. Two labs, started at the same moment
  by two users, ran together. Cisco routers use Netmiko; Nokia SR Linux needs Ansible.
- [x] **vrnetlab:** a normal user built a MikroTik router image, and it ran with KVM.
- [x] **`nlx setup`** installs, repairs and updates. A second run changes nothing. A
  setup that was killed halfway completes on the next run. It refuses to update Docker, containerlab or netlab while a lab runs.
- [x] **`nlx check`** (planned as `nlx doctor`), **`nlx add-user`** and **`nlx test`**.
- [x] **Docker's log files have a limit,** and `nlx check` warns when the disk is low.
