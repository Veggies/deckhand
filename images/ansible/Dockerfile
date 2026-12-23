# The practice image for the Ansible track.
#
# One practice container holds the player's machine (Ansible, editors) and all the
# servers that Ansible manages. Each server has its own network address, hostname,
# process list and files, made with Linux namespaces and an overlay filesystem, and
# runs a real sshd. See deckhand-servers for how a server is started.
#
# Why not something simpler or heavier:
# - Several sshd processes on different ports would share files and processes, so a
#   package installed on web1 would also appear on web2. Then "it worked on 2 of 3
#   servers" could not happen.
# - Docker inside Docker would behave like real servers too, but it adds a second
#   Docker daemon and a slower start, and gives nothing that Ansible can see.

ARG DEBIAN=debian:trixie-20261218-slim

# The files that every managed server starts with. Debian, because Ansible's own
# apt and service modules work on it without extra collections.
FROM ${DEBIAN} AS server
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      openssh-server python3 python3-apt sudo tini iproute2 iputils-ping procps curl ca-certificates \
 && rm -rf /var/lib/apt/lists/* /usr/share/doc/* /usr/share/man/* /etc/ssh/ssh_host_* \
 && useradd -m -s /bin/bash deploy \
 && echo 'deploy ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/deploy \
 && install -d -m 700 /root/.ssh && install -d -m 700 -o deploy -g deploy /home/deploy/.ssh

FROM ${DEBIAN} AS ansible
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv
RUN python3 -m venv /opt/ansible \
 && /opt/ansible/bin/pip install --no-cache-dir ansible-core==2.21.7 cryptography==50.0.2 \
      cffi==2.1.1 jinja2==3.1.6 markupsafe==3.0.4 packaging==26.4 pycparser==3.12 pyyaml==6.0.5 resolvelib==1.2.1 \
 && /opt/ansible/bin/pip uninstall -y pip \
 && rm /opt/ansible/bin/ansible-test \
 && find /opt/ansible -name ansible_test -type d -prune -exec rm -rf {} + \
 && find /opt/ansible -name tests -type d -prune -exec rm -rf {} +

FROM ${DEBIAN}
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      python3 openssh-client tini iproute2 iputils-ping procps util-linux \
      tmux jq less ncurses-term nano vim git curl ca-certificates \
 && rm -rf /var/lib/apt/lists/* /usr/share/doc/* /usr/share/man/* /usr/share/vim/vim91/doc /usr/share/vim/vim91/lang
COPY --from=ansible /opt/ansible /opt/ansible
COPY --from=server / /opt/server-files
COPY ansible.cfg /etc/ansible/ansible.cfg
COPY deckhand-servers deckhand-ready deckhand-start /usr/local/bin/
# The key that root on the player's machine uses to log in to every server.
RUN chmod 755 /usr/local/bin/deckhand-* \
 && for t in /opt/ansible/bin/ansible*; do ln -s "$t" /usr/local/bin/; done \
 && ssh-keygen -q -t ed25519 -N '' -C ansible -f /root/.ssh/id_ed25519 \
 && install -m 600 /root/.ssh/id_ed25519.pub /opt/server-files/root/.ssh/authorized_keys \
 && install -m 600 -o 1000 -g 1000 /root/.ssh/id_ed25519.pub /opt/server-files/home/deploy/.ssh/authorized_keys
ENV LANG=C.UTF-8 EDITOR=nano
ENTRYPOINT ["tini", "-g", "--"]
CMD ["deckhand-start"]
