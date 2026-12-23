# Settings for the Chef client. Local mode reads this file from /root/.cinc/config.rb,
# and chef-solo reads it from /etc/cinc/client.rb.

# Keep saved node data out of the player's folder.
node_path '/var/lib/cinc/nodes'
cookbook_path ['/work/cookbooks']

# A container has no hardware serial number, and looking for one logs an error on every run.
ohai.plugin[:shard_seed][:sources] = [:fqdn]
