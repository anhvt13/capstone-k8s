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

#---Trouble shooting---#
# RBAC (Role-Based Access Control) issue: Configure kubectl accessible from worker-node

# 1.Retrieve the administrator kubeconfig from the master node, copy its contents
sudo cat /etc/kubernetes/admin.conf

# 2.On the worker node, back up the existing kubeconfig file and create the correct directory structure:
sudo mv /root/.kube /root/.kube.backup
sudo mkdir -p /root/.kube
sudo chmod 700 /root/.kube

# 3.Open the configuration file
sudo nano /root/.kube/config

# 4.Replace its contents with the administrator kubeconfig copied from the master node.

# 5.Set appropriate ownership and permissions
sudo chown root:root /root/.kube/config
sudo chmod 600 /root/.kube/config

# Verify the authenticated Kubernetes identity:
sudo kubectl auth whoami
Username:kubernetes-admin

kubectl get nodes
NAME           STATUS   ROLES           AGE   VERSION
ip-10-0-2-71   Ready    <none>          60m   v1.37.3
master         Ready    control-plane   37h   v1.37.3
