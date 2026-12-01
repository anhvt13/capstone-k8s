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

## Project Architecture

![K8s Architecture Diagram](images/K8s-Architecting.jpg)

### Solution - Kubernetes Ingress as the external entry point of BFF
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
  - 
   


