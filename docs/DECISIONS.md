# Decisions

The choices that shape nlx, each with the date it was made. [`ROADMAP.md`](ROADMAP.md)
says what is still to do.

- **Decided** is fixed: change it only by a new decision that says so.
- **Proposed** is a recommendation that waits for a yes or a no.
- **Open** needs an answer before the work that depends on it.

"Checked" below means checked on 2026-12-29 by rendering lab files with netlab 26.13 and
by reading the current source of netlab, containerlab and vrnetlab. No lab was started.

## Decided

| ID | Decision | Why |
|---|---|---|
| D-11 | **The `netops` group gets `sudo` without a password** (2026-12-29). | netlab calls `sudo` while it starts a lab, and Docker access already gives root (D-02). |
| D-13 | **Labs and Docker use `172.30.0.0/15` by default,** for now (2026-12-29). `--range` changes it at the first setup. | netlab's own default is a random `192.168.ID.0/24`, which can match an office network. |

## Proposed

| ID | Decision | Why |
|---|---|---|
| D-01 | **nlx installs, checks, updates and removes the lab server. netlab runs the labs.** Operators use `netlab up`, `down`, `status` and `connect` directly. | netlab already has these commands. A second set would need its own tests, documents and fixes at every netlab release. |
| D-02 | **Every lab user is trusted as an administrator of the lab server,** and the server is used for labs only. nlx has no service that runs commands for users. | netlab refuses to start a lab unless the user is in the `docker` and `clab_admins` groups, and it calls `sudo`. A lab file can also load Python code and mount host folders. Keeping users apart from root means building a gateway that checks every lab file. The cost of this choice: a user could change the logs. |
| D-03 | **Shared use comes from netlab's own settings,** which nlx writes to `/etc/netlab/defaults.yml`: the `multilab` plugin, automatic lab IDs, one status file, one lock file and one management address pool. | Checked: two copies of a lab got their own ID, name and management subnet from these settings alone. |
| D-04 | **A lab reaches real equipment through netlab's `clab.uplink`,** set to a dedicated network port. nlx makes no permanent bridge. | Checked: netlab connects a link with one node and `bridge: br-lab` to nothing, with no error. With three or more nodes it deletes `br-lab` when the lab stops. `clab.uplink` renders the right link. Not yet tested with traffic. |
| D-05 | **The second network port is optional.** Without it, setup finishes and labs stay inside the server. | Many teams start with a server that has one port in use. |
| D-06 | **Cisco IOL and IOL-L2 join the Catalyst 8000V in the first release.** | IOL needs 768 MB of memory and no KVM. A Catalyst 8000V needs 4 GB and about 5 minutes to start. IOL-L2 also gives the team a switch, which the first release lacks. |
| D-07 | **The shared Python package service becomes its own project,** or waits until after the first release. | It is a publishing system with its own users, locks, rollback and tests. A lab server does not need it. |
| D-08 | **nlx fetches exact versions and checks each one's SHA-256.** containerlab comes from its GitHub release, not from its apt repository. | containerlab's documented apt setup uses `trusted=yes`, which turns off signature checks. |
| D-09 | **nlx is one Bash file.** It installs itself to `/usr/local/bin/nlx`. To update a server, run setup from a newer copy. | One file is easy to download, read and check. Nothing has to be installed before it. |
| D-10 | **Python 3.13 and Ansible 11.10,** not the newest of each. | Tested on 2026-12-29: `ansible-pylibssh` 1.4.0 has no package for Python 3.15, and netlab 26.13's installer holds Ansible at 11.10. |
| D-12 | **Setup writes `/etc/netlab/defaults.yml` and `/etc/docker/daemon.json` once.** | The team keeps its image versions there. An update must not undo them. |

## Open

| ID | Question |
|---|---|
| O-01 | Which physical server is the second test target? The first is a disposable virtual machine with KVM inside it (2026-12-29). |
| O-02 | Which Cisco images does the team have, and does the license allow their use outside Cisco Modeling Labs? |
| O-03 | Does the server reach the internet directly, or through a proxy, a package mirror or a company certificate authority? |
| O-04 | Can labs carry company data, such as real configurations? If so, D-02 needs a second look. |
