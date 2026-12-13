# Capstone Kubernetes Infrastructure

## Project Overview
### Introduction
 - This project demonstrates how to deploy a microservice-based application on Kubernetes using Minikube as a local development environment.
 - The application consists:
    - BFF (Backend for Frontend): Exposes application APIs to external clients and coordinates requests to backend services
    - Driver Service: Provides driver-related business functionality and communicates with external infrastructure such as PostgreSQL and Redis
    - Redis Cache: An in-cluster caching layer reduces repeated database queries and improves application response times
    - External PostgreSQL Database: A relational database hosted outside Kubernetes cluster
    - The local environment uses Minikube with the Docker driver and containerd runtime.

### Project Objective
 - Microservice Deployment: Deploy the BFF and Driver microservices using Kubernetes Deployments, with independently managed Pods and container configurations
 - Service Discovery and Networking: Use ClusterIP Services to enable internal communication and DNS-based service discovery between workloads
 - External Access and Routing: Configure an Ingress resource with the NGINX Ingress Controller to route HTTPS requests from bff.com to the BFF service
 - TLS and Secret Management: Use Kubernetes Secrets to store and mount TLS certificates, private keys, and application credentials required for secure communication
 - Caching Integration: Deploy Redis as a Kubernetes Deployment and expose it through a ClusterIP Service for internal application access
 - External Database Connectivity: Connect the Driver microservice to PostgreSQL hosted outside the Kubernetes cluster
 - Infrastructure as Code: Use Terraform with the Kubernetes Provider to define and manage Kubernetes resources, including Deployments, Services, Ingress, and Secrets
 - Resource requests and limits establish container resource boundaries, while HorizontalPodAutoscaler (HPA) provides automatically scaling the workload to match demand

## Project Architecture

![K8s Architecture Diagram](images/K8s-Architecting.jpg)

### Solution - Kubernetes Ingress as the external entry point of BFF service
- Decision made: uses Kubernetes Ingress as the external entry point for the BFF microservice. HTTPS traffic is routed through a centralized NGINX Ingress Controller.
- Alternatives considered:
   - Service NodePort type exposing:  -> Does NOT provide hostname-based routing, useful for local development
   - Service LoadBalancer type exposing -> suitable for cloud environments
- Advantages: Centralized external entry point - provides a single endpoint for external application traffic
- Disadvantages: Requests pass through additional networking and proxy layers, making issues such as HTTP 502, TLS failures, and port routing issue to diagnose.
- Trade-off:
   - Hostname-based routing provides a centralized entry point as the architecture grows
   - Operational and network complexity: Introduces additional infrastructure component, deployment, configuration, proxy bound
- Technical challenges:
   - With the Docker driver on macOS, Minikube runs inside Docker's networking environment. The node's internal IP isn't directly routable from macOS.
   - Keep getting the network connection timed out on domain `https://bff.com`
- Ingress represent its IP address identical with minikube's IP address
    
| NAME        | CLASS | HOST    | ADDRESS      | PORTS   |
|-------------|-------|---------|--------------|---------|
| bff-ingress | nginx | bff.com | 192.168.49.2 | 80, 443 |  

 - Ingress controller publish connection via Services NodePort

 | NAME                      | TYPE     | CLUSTER-IP     | EXTERNAL-IP | PORT(S)                     |
 |---------------------------|----------|----------------|-------------|-----------------------------|
 | ingress-nginx-controller  | NodePort | 10.106.74.160  | none        | 80:31577/TCP, 443:32486/TCP |

- Solution:
- Establish a port forwarding from Mac to ingress controller published port: `sudo kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 443:443`  
  Mac: localhost:443 ──► Kubernetes: ingress-nginx-controller:443
- Edit your Mac's hosts file: sudo nano /etc/hosts: `127.0.0.1 bff.com`
- Access BFF service through custom domain with forwarded port: `https://bff.com`
- Result:
  - Access BFF service through NodePort  
  ![Access_NodePort](images/K8s-NodePort.png)
  - Access BFF service through domain `https://bff.com`  
  ![Access_Domain](images/K8s-ingress.png)

### Solution - Topology Spread Constraints
- Decision made: Topology spread constraints to control how Pods are spread across your cluster among failure-domains such as regions, zones, nodes, and other user-defined topology domains.
- Advantages: 
  - This can help to achieve high availability as well as efficient resource utilization.
  - Reduces the risk of concentrating replicas on a single node.
- Trade-off: 
  - DoNotSchedule: strictly distribution can leave Pods in Pending state when eligible nodes are unavailable or insufficient. This prioritizes placement guarantees over scheduling flexibility.
  - ScheduleAnyway: scheduling flexibility help maintaining the desired replica count. May allow uneven distribution.

Set up NoSchedule taint to prevents ordinary application Pods from being scheduled on the control-plane node.

```
kubectl taint nodes minikube node-role.kubernetes.io/control-plane=:NoSchedule
```

# Self-Managed Kubernetes Cluster on AWS EC2

## Project Objective
 - Build a self-managed kubernetes cluster manually using EC2 instances
 - Master Node - Control Plane: Manages the cluster and schedules workloads
 - Worker Nodes - Data Plane: Run container workloads inside Pods
 - Container Runtime: containerd
 - Cluster Bootstrap: kubeadm
 - Pod Networking: CNI plugin (Calico)
 - Operating System: Ubuntu
 - Apply High Availability Cluster architecture

## Project Architecture

![K8s Self Managed Architecture Diagram](images/K8s-Self-Manage-Architecting.jpg)

## Self-Manage Kubernetes cluster with `kubeadm`
### Setup Master Node
#### 1. Provision EC2 Instances
 - Create one EC2 instance as master node
 - Create one or more  EC2 instances as worker node(s)
 - Place instances inside the same AWS VPC
 - Configure Security Groups to allow required Kubernetes control-plane, node, and CNI traffic - following Kubernetes port & protocol [guideline](https://kubernetes.io/docs/reference/networking/ports-and-protocols/)
#### 2. Install Container Runtime
 - Install `containerd` as higher-level container runtime that manages the container lifecycle
 - Install `runc` as low-level command tool that creates and runs containers
 - Configure `crictl` (container runtime CLI) to work with `containerd`
#### 3. Install Kubernetes Components
 - `kubeadm`: Cluster initialization and node joining
 - `kubelet`: Node agent responsible for managing Pods
 - `kubectl`: CLI for interacting with the Kubernetes API
#### 4. Install Container Network Interface (CNI) Plugin
 - Install a CNI plugin such as Calico. The CNI is responsible for:
 - Assigning Pod Network CIDR
 - Establishing Pod-to-Pod communication
 - Configuring network interfaces and routes
 - Enabling communication between Pods across different worker nodes
#### 5. Initialize Control Plane
 - Execute `sudo kubeadm init --pod-network-cidr=192.168.0.0/16 --service-cidr=10.96.0.0/12 --apiserver-advertise-address=<master-private-ip> --node-name master` which is responsible for:
 - Initializes the Kubernetes control plane: kube-apiserver, kube-scheduler, kube-controller-manager, etcd
 - Configure the Pod CIDR
 - Configure the Service CIDR
 - Configure kubectl
### 6. Install Calico as CNI adds-on

### Setup Worker Node
#### 1. Perform similarly process on Master Node from steps 1-4
#### 2. Join to Master Node 
 - Execute the join command generated by kubeadm init on each worker node:
`sudo kubeadm join <master-private-ip>:6443 --token <token> --discovery-token-ca-cert-hash sha256:<hash>`

### Troubleshooting

---
 - Problem: worker node's kubeconfig was using its node authorization - which restricts its access to its own Node object and related resources. Executing on the EC2 worker node, Kubernetes returned an authorization error:
```
kubectl get nodes
E1213 13:05:01.419017    2651 memcache.go:381] "Couldn't get current server API group list" err="Get \"http://localhost:8080/api?timeout=32s\": dial tcp 127.0.0.1:8080: connect: connection refused"
The connection to the server localhost:8080 was refused - did you specify the right host or port?
```
 - Solution: overwrite node's kubeconfig with administrator kubeconfig from the master node - provides administrative access to the Kubernetes cluster

#### 1. Retrieve the administrator kubeconfig from the master node, copy its contents
`sudo cat /etc/kubernetes/admin.conf`

#### 2. On the worker node, back up the existing kubeconfig file and create the correct directory structure:
```
sudo mv /root/.kube /root/.kube.backup
sudo mkdir -p /root/.kube
sudo chmod 700 /root/.kube
```
#### 3. Open the configuration file
`sudo nano /root/.kube/config`
#### 4. Replace its contents with the administrator kubeconfig copied from the master node.
#### 5. Set appropriate ownership and permissions
```
sudo chown root:root /root/.kube/config
sudo chmod 600 /root/.kube/config
```
#### 6. Verify the authenticated Kubernetes identity (execute at worker node): `sudo kubectl auth whoami`
Expecting output: `Username:kubernetes-admin`  

Retrieve the same nodes status from master & worker nodes from: `kubectl get nodes`

| NAME         | STATUS | ROLES         | AGE  | VERSION  |
|--------------|--------|---------------|------|----------| 
| ip-10-0-2-71 | Ready  | none          | 60m  | v1.37.3  | 
| master       | Ready  | control-plane | 37h  | v1.37.3  |

### Kubernetes Networking

---
Three different network ranges serve different purposes.

| NETWORK      | DEFAULT        | RESPONSIBILITY                     |
|--------------|----------------|------------------------------------|
| VPC CIDR     | 10.0.0.0/16    | EC2 instance networking            |
| Pod CIDR     | 192.168.0.0/16 | Pod's IP allocation and networking |
| Service CIDR | 10.96.0.0/12   | ClusterIP allocation               |

### Key Consideration:
 - Self-managed Kubernetes provides greater control over cluster architecture and configuration, but introduces additional operational complexity

## Upgrade Kubernetes cluster
 - Upgrade one minor version at a time. Skipping MINOR versions when upgrading is **unsupported**
 - Strategy: Rolling Update - Upgrading one nodes at a time
 - Alternative considered: 
    - All at once: Where all nodes are drained and upgraded simultaneously -> Significant operational risks with cluster-wide downtime
    - Blue/green: Stand up a new cluster running on target Kubernetes version then switch traffic over -> Requires doubling infrastructure temporarily, introduces additional operational complexity on self-managed cluster
 - Advantages: Zero-downtime application availability, Lower infrastructure overhead
 - Disadvantages: High manual operation on node-by-node and risk of human error, slow rollout/ rollback duration
### 1. Changing the package repository
 - Align to next available minor release from Kubernetes package repository - [guidelines](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/change-package-repository/)
 - [K8s released version repository](https://github.com/kubernetes/kubernetes/tree/master/CHANGELOG)
 - Determine which available version packages to upgrade to
```
sudo apt update
sudo apt-cache madison kubeadm
```
### 2. Upgrading control plane nodes
#### 2.1 Upgrade `kubeadm`
```
# replace x in 1.37.x-* with the latest patch version
sudo apt-mark unhold kubeadm && \
sudo apt-get update && sudo apt-get install -y kubeadm='1.37.x-*' && \
sudo apt-mark hold kubeadm
```
 - Verify the upgrade got the expected version: `kubeadm version`
 - Verify the upgrade plan: `sudo kubeadm upgrade plan` - It is a planning and validation step which identify all control-plane components that need upgrading before actually performing the upgrade.

```
[upgrade] Fetching available versions

Components that must be upgraded manually after you have upgraded the control plane:
COMPONENT                 CURRENT       TARGET
kubelet                   1.36.0        1.37.0

Upgrade to the latest version in the v1.33 series:

COMPONENT                 CURRENT       TARGET
kube-apiserver            v1.36.0       v1.37.0
kube-controller-manager   v1.36.0       v1.37.0
kube-scheduler            v1.36.0       v1.37.0
kube-proxy                v1.36.0       v1.37.0

You can now apply the upgrade.
```
 - Apply the upgrade by run this command: 
```
# replace x with the patch version you picked for this upgrade
sudo kubeadm upgrade apply v1.37.x
```
   Once the upgrade finished successfully, you should see its outcome:
```
[upgrade/successful] SUCCESS! Your cluster was upgraded to "v1.37.x". Enjoy!
[upgrade/kubelet] Now that your control plane is upgraded, please proceed with upgrading your kubelets if you haven't already done so.
```
#### 2.2 For the other control plane nodes
 - Same as the first control plane node but **use**: `sudo kubeadm upgrade node` instead of `sudo kubeadm upgrade apply`
#### 2.3 Drain the node
 - Safely evicts the running pods and marks it unschedulable - preventing the scheduler from placing any new pods onto it
```
# replace <node-to-drain> with the name of your node you are draining
kubectl drain <node-to-drain> --ignore-daemonsets
```
#### 2.4 Upgrade `kubelet` and `kubectl`
 - Upgrade the kubelet and kubectl
```
# replace x in 1.37.x-* with the latest patch version
sudo apt-mark unhold kubelet kubectl && \
sudo apt-get update && sudo apt-get install -y kubelet='1.37.x-*' kubectl='1.37.x-*' && \
sudo apt-mark hold kubelet kubectl
```
 - Restart the kubelet
```
sudo systemctl daemon-reload
sudo systemctl restart kubelet
```
   
#### 2.5 Uncordon the node
 - Bring the node back online by marking it schedulable
 ```
 # replace <node-to-uncordon> with the name of your node
 kubectl uncordon <node-to-uncordon>
 ```
### 3. Upgrading worker nodes
#### 3.1 Changing the package repository
 - [guidelines](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/change-package-repository/)
#### 3.2 Upgrade `kubeadm` and `kubectl`
```
sudo apt-mark unhold kubeadm kubectl && \
sudo apt-get update && sudo apt-get install -y kubeadm='1.37.x-*' kubectl='1.37.x-*' && \
sudo apt-mark hold kubeadm kubectl
 
sudo kubeadm upgrade node
```

#### 3.3 Drain the node
```
kubectl drain <node-to-drain> --ignore-daemonsets
```  
#### 3.4 Upgrade `kubelet`
 - Upgrade the kubelet
```
sudo apt-mark unhold kubelet && \
sudo apt-get update && sudo apt-get install -y kubelet='1.37.x-*' && \
sudo apt-mark hold kubelet
```
 - Restart the kubelet
```
sudo systemctl daemon-reload
sudo systemctl restart kubelet
```
#### 3.5 Uncordon the node
```
kubectl uncordon <node-to-uncordon>
```

## Kubernetes ETCD Backup And Restore
### What is etcd
 - etcd is the key-value database that stores the whole state of the cluster: every pod, deployment, secret, config map and so on. If you lose the etcd data, you lose the cluster, even if the nodes are still running. That is why taking a backup of etcd is an important
 - On a kubeadm cluster, etcd runs as a static pod on the control plane node. Its manifest is `/etc/kubernetes/manifests/etcd.yaml` and its data is in `/var/lib/etcd` on the node.
### etcdctl and etcdutl

 - `etcdctl` talks to a running etcd server over the network. Use to take the **backup** as a snapshot file
 - `etcdutl` works directly on etcd data files. Use to **restore** from a snapshot

### Backup and Restore workflow
![K8s ETCD Backup/Restore Diagram](images/K8s-etcd-backup-restore.jpg)

### 1. Install `etcdctl` and `etcdutl` on the control plane node
```
# Check the etcd version on the cluster and download the same version of the tools
kubectl -n kube-system describe pod -l component=etcd | grep Image:

ETCD_VER=v3.7.0
curl -LO https://github.com/etcd-io/etcd/releases/download/${ETCD_VER}/etcd-${ETCD_VER}-linux-arm64.tar.gz
tar xzf etcd-${ETCD_VER}-linux-arm64.tar.gz
sudo install -m 755 etcd-${ETCD_VER}-linux-arm64/etcdctl etcd-${ETCD_VER}-linux-arm64/etcdutl /usr/local/bin/

etcdctl version
etcdutl version
```

### 2. Take the backup
```
sudo etcdctl \
--endpoints=https://127.0.0.1:2379 \
--cacert=/etc/kubernetes/pki/etcd/ca.crt \
--cert=/etc/kubernetes/pki/etcd/server.crt \
--key=/etc/kubernetes/pki/etcd/server.key \
snapshot save snapshot.db
```
Extracting all required parameters from etcd manifest 
```
sudo cd /etc/kubernetes/manifests/
sudo cat etcd.yaml
```

| etcdctl params | etcd key from the manifest | Default value on the cluster          |
|----------------|----------------------------|---------------------------------------|
| `--endpoints`  | `--listen-client-urls`     | `https://127.0.0.1:2379`              |
| `--cacert`     | `--trusted-ca-file`        | `/etc/kubernetes/pki/etcd/ca.crt`     |
| `--cert`       | `--cert-file`              | `/etc/kubernetes/pki/etcd/server.crt` |
| `--key`        | `--key-file`               | `/etc/kubernetes/pki/etcd/server.key` |

Verify the snapshot
```
sudo etcdutl --write-out=table snapshot status snapshot.db
```
### 3. Restore the backup
 - In order to prevent the Kubernetes API servers from writing to etcd while you're restoring an older etcd snapshot. Also recommends restarting Kubernetes components (kube-scheduler, kube-controller-manager, kubelet) to ensure that they don't rely on some stale data. Follow these steps to restore etcd:
     - stop all API server instances
     - restore state in all etcd instances
     - restart all API server instances

 - Stop all K8s component by move all manifest files into a `tmp` directory 
   ```
   # Stop the control plan by move all manifest file out of /etc/kubernetes/manifests directory
   cd /etc/kubernetes/manifests
   sudo mv *.yaml /tmp
   
   sudo ls -l /tmp       # expected to see all k8s component manifest file located here
   ```
 - Restore the snapshot into a new data directory (ex: /var/lib/etcd-backup). The directory must NOT exist already.  
  `sudo etcdutl snapshot restore snapshot.db --data-dir /var/lib/etcd-backup`  

 - Point etcd to the new directory. Edit the etcd manifest and change the hostPath of the volume named etcd-data from `/var/lib/etcd` to `/var/lib/etcd-backup`. Do NOT change anything else.
   ```
    sudo vi /etc/kubernetes/manifests/etcd.yaml

     volumes:
     - hostPath:
       path: /var/lib/etcd-backup     # was /var/lib/etcd
       type: DirectoryOrCreate
     name: etcd-data
   ```
   
 - Restart control plan by move all K8s components from `tmp` directory back to directory `/etc/kubernetes/manifests`
 - The kubelet sees that the manifest has changed and recreates the etcd pod on its own, this takes a few minutes. If the etcd or the API server containers do not come back after a couple of minutes, restart the kubelet
   ```
   # Restart the control plan
   cd /etc/kubernetes/manifests
   sudo mv /tmp/*.yaml .
   
   # Restart kubelet
   sudo systemctl restart kubelet
   ```
   
 - Pre-backup: Deployed 3 pods on worker node, simulate etcd becomes unavailable by delete the deployment and make sure there's no pod running  
   ![K8s Pre Backup](images/K8s-pre-backup.png)
 - Backup and restore etcd: Validate etcd manifest was mounted to new hostPath directory. Restart both control plane and kubelet then deployment is back to the state of the backup
   ![K8s Restored](images/K8s-restored.png)


# Highly Available (HA) Kubernetes Clusters
 - The HA architecture aims to eliminate single points of failure by distributing control-plane components across multiple Availability Zones
 - Continuous Cluster Management: By running multiple redundant control plane nodes behind a load balancer, the Kubernetes API remains reachable and responsive if a master node goes offline
 - Data Persistence and Quorum: Replicating the etcd key-value store across multiple nodes ensures that the cluster's configuration and state are never lost.
 - Uninterrupted Application Traffic and Zero-Downtime Maintenance

## Project Overview
 - Solution: Stacked etcd. This approach requires less infrastructure. The etcd members and control plane nodes are co-located
 - Control Plane: Manages cluster operations, scheduling, API requests, and overall cluster state. At least three control plane nodes across separate AZs
 - Worker Nodes: Run application workloads through Kubernetes Pods
 - Container Runtime: Uses containerd to manage container lifecycle and execution
 - Networking: Uses a Kubernetes CNI plugin Calico to enable Pod-to-Pod communication across nodes
 - Load Balancing: Uses an AWS Network Load Balancer (NLB) as the stable API endpoint for the HA control plane
 - Networking Infrastructure: Uses private subnets and NAT Gateway connectivity to allow worker nodes to retrieve container images and access external resources
## Project Architecture
![K8s HA Cluster Architecture Diagram](images/K8s-HA-Architecting.jpg)

## Build the HA Kubernetes clusters
### 1. Setup Master Node
 - Following the process to setup master node from self-manage cluster on steps 1-4
### 2. Initialize the Control Plane
 - Execute command: `sudo kubeadm init --control-plane-endpoint <NLB_DNS>:<NLB_PORT> --upload-certs --pod-network-cidr=192.168.0.0/16`
 - Once the initialize finished successfully, you should see its outcome:
   ```
   Your Kubernetes control-plane has initialized successfully!
   To start using your cluster, you need to run the following as a regular user:

      mkdir -p $HOME/.kube
      sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
      sudo chown $(id -u):$(id -g) $HOME/.kube/config

   Alternatively, if you are the root user, you can run:
    export KUBECONFIG=/etc/kubernetes/admin.conf

   You should now deploy a pod network to the cluster.
   Run "kubectl apply -f [podnetwork].yaml" with one of the options listed at:
    https://kubernetes.io/docs/concepts/cluster-administration/addons/

   You can now join any number of control-plane nodes running the following command on each as root:
    kubeadm join <NLB_DNS>:6443 --token <value> --discovery-token-ca-cert-hash sha256:<value> --control-plane --certificate-key <value>

   Please note that the certificate-key gives access to cluster sensitive data, keep it secret!
   As a safeguard, uploaded-certs will be deleted in two hours; If necessary, you can use
   "kubeadm init phase upload-certs --upload-certs" to reload certs afterward.

   Then you can join any number of worker nodes by running the following on each as root:
    kubeadm join <NLB_DNS>:6443 --token <value> --discovery-token-ca-cert-hash sha256:<value>
   ```
### 3. Join Control Planes into cluster
   - Successful joined a control plane outcome:
      ```
      This node has joined the cluster and a new control plane instance was created:
    
      * Certificate signing request was sent to apiserver and approval was received.
      * The Kubelet was informed of the new secure connection details.
      * Control plane label and taint were applied to the new node.
      * The Kubernetes control plane instances scaled up.
      * A new etcd member was added to the local/stacked etcd cluster.
      ```
### 4. Setup Worker Node
 - Following the process to setup worker node from self-manage cluster
### 5. Joining Worker Node(s) into cluster
 - Success joined a work node outcome:
    ```
    This node has joined the cluster:
    * Certificate signing request was sent to apiserver and a response was received.
    * The Kubelet was informed of the new secure connection details.
    ```
### 6. Verify complete HA K8s cluster
 - Three master nodes and three worker nodes are distributing across multiple Availability Zones manage deployment of three resilient pods  
   ![K8s HA Cluster](images/K8s-HA-Cluster.png)

 - Simulate an AZ outage where the failure of master-node-1 won't effect to the cluster, get access to master-node-2 at another AZ to monitor pods resilient     
   ![K8s CP Outage](images/K8s-CP-Outage.png)

 - Cluster will be freezes and all access to it will be denied when total 2/3 master nodes are failed -> quorum loss  
   ![K8s Quorum Loss](images/K8s-Quorum-Loss.png)

   
## Troubleshooting
### NLB Hairpinning with Client-IP Preservation
- Problem: The important detail is that EC2 master node was doing two jobs.
  - Acting as the client connecting to the Kubernetes API through the internal NLB
  - Acting as the only registered backend target receiving traffic from the NLB

Consequently, the NLB could forward master node's connection back to node itself. This is known as *hairpinning*, also called a loopback connection  
With client-IP preservation enabled, the NLB retains the original source IP when forwarding traffic to the target. For example:

| Connection Stage  | Source IP  | Destination IP |
|-------------------|------------|----------------|
| master-node → NLB | 10.0.2.12  | 10.0.2.247     |
| NLB → master-node | 10.0.2.12  | 10.0.2.12      |

The second connection is problematic because NLB retains the client's source IP. Then forwarding the traffic to registered target which is exactly the same master node.  
Introduce a hairpin scenario when *client-IP preservation* is *enabled* which configured in target group by default.
- Solution: **Disable** preserve client IP addresses. The NLB uses its own private IP as the source address when forwarding to the target.
```
  aws elbv2 modify-target-group-attributes \
  --target-group-arn <TARGET_GROUP_ARN> \
  --attributes Key=preserve_client_ip.enabled,Value=false \
  --region <AWS_REGION>
```
Different source and destination IPs on the traffic and this avoids the loopback connection issue

  | Connection Stage  | Source IP   | Destination IP |
  |-------------------|-------------|----------------|
  | master-node → NLB | 10.0.2.12   | 10.0.2.247     |
  | NLB → master-node | 10.0.2.247  | 10.0.2.12      |
  

### Quorum
 - Quorum of etcd is the **minimum** number of nodes that needs to keep the cluster functioning
 - Quorum formular = (Total Nodes / 2) + 1
 - In etcd cluster running in HA mode, it needs a quorum of etcd nodes to be perform read / write operations.
   Without quorum, etcd cannot elect a leader or commit new writes. The Kubernetes API server can **NOT** create, update, or delete resources, and the scheduler cannot place new pods.
 - Example: for 3 nodes etcd cluster, the quorum is 2 nodes. If only 1 etcd node is available, the api-server won't let you access for write/read cause the etcd could not reach
   a quorum required. The cluster will be freezes and access to it will be denied as consequent which been described above.


