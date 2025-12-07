# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  # 1. Use the input image bento/ubuntu-24.04
  config.vm.box = "bento/ubuntu-24.04"

  # 2. Forward guest port 7070 to host port 9090
  config.vm.network "forwarded_port", guest: 7070, host: 9090

  config.vm.network "private_network", ip: "192.168.56.10"

  config.vm.provider "virtualbox" do |vb|
    # 3. Set up VM memory to 2GB
    vb.memory = "2048"
    vb.cpus = 2
    vb.gui = true
  end

  config.vm.provision "shell", path: "provision.sh"
end