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
  - ScheduleAnyway: scheduling flexibility help maintaining the desired replica count. May allow uneven distribution,

Set up NoSchedule taint to prevents ordinary application Pods from being scheduled on the control-plane node.

```
kubectl taint nodes minikube node-role.kubernetes.io/control-plane=:NoSchedule
```


    
    

