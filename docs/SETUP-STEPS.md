# What setup does, and why

`nlx setup` does these steps in this order. The install steps were first done by hand on
a clean Ubuntu 26.04 virtual machine on 2026-12-29. The exact versions are at the top of
the `nlx` script.

| Step | What | Why it is done this way |
|---|---|---|
| 1 | Stop if the server is not Ubuntu 26.04 on amd64, or has Ubuntu's `docker.io`, `podman-docker` or the Docker snap | They conflict with Docker's own packages |
| 2 | Stop if `netops` is one account's private group and that account's home folder is open to the group | Each lab user could read that home folder |
| 3 | Stop if the server already has a route inside the lab address range | A lab could cut off SSH |
| 4 | Install the Ubuntu packages netlab and vrnetlab use | `make`, `git`, `sshpass`, `acl`, `jq` |
| 5 | Write `/etc/docker/daemon.json`, once | Limits log files, which Docker does not. Keeps Docker's networks inside the range |
| 6 | Write `/etc/netlab/defaults.yml`, once | See "netlab settings" below |
| 7 | Allow more inotify instances, in `/etc/sysctl.d/90-nlx.conf` | Each Cisco XRd router needs 4000. Ubuntu allows 128, and XRd then stops at its start |
| 8 | Install Docker from Docker's repository and containerlab from its GitHub release | containerlab's documented apt repository turns off signature checks |
| 9 | Install `uv` in `/usr/local/bin`, and Python in `/opt/nlx/python` | By default `uv` run by root installs into root's home folder, which nobody else can open |
| 10 | Install netlab with Ansible and Netmiko on Python 3.13 | `ansible-pylibssh` has no package for Python 3.15. netlab's installer holds Ansible at 11.10 |
| 11 | Install Nokia's Ansible collection from GitHub | SR Linux needs it. Ansible Galaxy was down during the build |
| 12 | Make the `netops` group, its `sudo` rule and the shared folders | Default ACLs keep each file open to the team, whatever a user's umask. `sudo` asks for no password, because netlab calls it while it starts a lab |
| 13 | Check out vrnetlab at one commit in `/srv/nlx/vrnetlab`, and tell git to trust it for all users | Its last tagged release is from January 2025. Without the trust setting git refuses everyone but the owner |
| 14 | Put each lab user in `netops`, `docker` and `clab_admins` | netlab checks for the last two by name |

## netlab settings

| Setting | Without it |
|---|---|
| `provider: clab` | netlab uses libvirt |
| `plugin: [ multilab ]` and `auto_id` | Only one lab can run |
| `lab_status_file` in `/srv/nlx/state` | Each user sees only their own labs |
| `multilab.lock` | Two people who start labs together can collide |
| Management addresses `172.30.ID.0/24` | netlab picks a random `192.168.ID.0/24`, which can match an office network |

## Not used

`netlab install` is not used: it installs with pip, and its `ubuntu` script upgrades the
whole server. `netlab connect NODE COMMAND` reports success when the command fails, so the
lab test calls `docker exec`.
