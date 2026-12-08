# Kubernetes port & protocol: https://kubernetes.io/docs/reference/networking/ports-and-protocols/
# Installing `kubeadm` (Ref: https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/)

# 1.Disable swap using the below commands
sudo -i
sudo swapoff -a
sudo sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab

# 2.Forwarding IPv4 and letting iptables see bridged traffic
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

# sysctl params required by setup, params persist across reboots
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

# Apply sysctl params without reboot
sudo sysctl --system

# Verify that the br_netfilter, overlay modules are loaded by running the following commands:
lsmod | grep br_netfilter
lsmod | grep overlay

# Verify that the net.bridge.bridge-nf-call-iptables, net.bridge.bridge-nf-call-ip6tables, and net.ipv4.ip_forward system variables are set to 1 in your sysctl config by running the following command:
sysctl net.bridge.bridge-nf-call-iptables net.bridge.bridge-nf-call-ip6tables net.ipv4.ip_forward

# 3.Install container runtime
curl -LO https://github.com/containerd/containerd/releases/download/v2.4.1/containerd-2.4.1-linux-arm64.tar.gz
sudo tar Cxzvf /usr/local containerd-2.4.1-linux-arm64.tar.gz
curl -LO https://raw.githubusercontent.com/containerd/containerd/v2.4.1/containerd.service
sudo mkdir -p /usr/local/lib/systemd/system/
sudo mv containerd.service /usr/local/lib/systemd/system/
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml
sudo sed -i 's/SystemdCgroup \= false/SystemdCgroup \= true/g' /etc/containerd/config.toml

sudo systemctl daemon-reload
sudo systemctl enable --now containerd

# Check that the systemd cgroup driver is enabled. This must print "SystemdCgroup = true"
grep SystemdCgroup /etc/containerd/config.toml

# Check that containerd service is up and running
systemctl status containerd

# 4.Install runc
curl -LO https://github.com/opencontainers/runc/releases/download/v1.6.0/runc.arm64
sudo install -m 755 runc.arm64 /usr/local/sbin/runc

# 5.Install the CNI plugins
curl -LO https://github.com/containernetworking/plugins/releases/download/v1.10.0/cni-plugins-linux-arm64-v1.10.0.tgz
sudo mkdir -p /opt/cni/bin
sudo tar Cxzvf /opt/cni/bin cni-plugins-linux-arm64-v1.10.0.tgz

# 6.Install kubeadm, kubelet and kubectl
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl gpg

sudo mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.37/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.37/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt-get update
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl
sudo systemctl enable --now kubelet

kubeadm version
kubelet --version
kubectl version --client

# 7.Configure crictl (container runtime CLI) to work with containerd
curl -LO https://github.com/kubernetes-sigs/cri-tools/releases/download/v1.37.0/crictl-v1.37.0-linux-arm64.tar.gz
sudo tar -C /usr/local/bin -xzf crictl-v1.37.0-linux-arm64.tar.gz
crictl --version
sudo crictl config runtime-endpoint unix:///run/containerd/containerd.sock

# 8.Initialize the control plane
sudo kubeadm init --pod-network-cidr=192.168.0.0/16 --apiserver-advertise-address=<private-ip-of-master-node> --node-name master
# Notes: 192.168.0.0/16 is the default pod network range of Calico and must NOT overlap with your EC2 VPC subnet
# Replace <private-ip-of-master-node> with the private IP address of this VM (hostname -I shows it).

# Verify success output:
# Your Kubernetes control-plane has initialized successfully!
# To start using your cluster, you need to run the following as a regular user:
#  mkdir -p $HOME/.kube
#  sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
#  sudo chown $(id -u):$(id -g) $HOME/.kube/config

# Alternatively, if you are the root user, you can run:
#  export KUBECONFIG=/etc/kubernetes/admin.conf

# You should now deploy a pod network to the cluster.
# Run "kubectl apply -f [podnetwork].yaml" with one of the options listed at:
#  https://kubernetes.io/docs/concepts/cluster-administration/addons/

# Then you can join any number of worker nodes by running the following on each as root:
# kubeadm join 10.0.2.77:6443 --token c9vkm7.84aee138r9ggbc4c --discovery-token-ca-cert-hash sha256:a51ee38c290dfb34b734540a867b0f06c8206c00ef550f50201009afe94dd5fa

# If you forgot to copy the command, you can execute the below command on the master node to generate the join command again
# kubeadm token create --print-join-command

# 9.Prepare kubeconfig
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

# 10.Install calico
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.33.0/manifests/v3_projectcalico_org.yaml
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.33.0/manifests/tigera-operator.yaml
curl https://raw.githubusercontent.com/projectcalico/calico/v3.33.0/manifests/custom-resources.yaml -O
kubectl apply -f custom-resources.yaml