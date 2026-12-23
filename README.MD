# Integrated Firewall

A container-based, modular, self-hosted network firewall combining **Pi-hole, DNSCrypt, and nftables**, orchestrated entirely through Ansible.

Once deployed, the architecture provides multiple ways to route traffic through the filtering infrastructure, including HTTP proxies, OpenVPN servers, and Tailscale exit nodes. All services are automatically configured to interact exclusively with the DNS resolvers enabled by the user.

The project has a strong focus on modularity: all components except nftables are containerized and can be safely enabled or disabled without leaving unnecessary traces on the host. Any option that modifies the host configuration is optional, and safeguards are implemented to ensure that changes made to the system can be reverted.

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Installation](#installation)

## Overview

The project aims to provide a centralized DNS and network filtering gateway capable of protecting both local network devices and remote clients.

It combines several independent services into a unified architecture:

- **Traffic routing:** Squid Proxy, Tailscale Exit Node, and OpenVPN Server.
- **DNS filtering:** Pi-hole for domain-based filtering and DNSCrypt for encrypted DNS resolution.
- **IP filtering:** nftables for network-level filtering based on destination IP addresses.
- **Administration:** A static homepage providing access to administrative interfaces.
- **Monitoring:** Prometheus and Grafana for monitoring containers and the host system.
- **Automation:** Ansible playbooks and roles for installing, configuring, and managing all components.

## Architecture

![Network architecture](docs/architecture.png)

The entire application is designed to be self-contained, using a dedicated Docker network to provide isolation and communication between services. Users can optionally expose selected services, such as the Pi-hole DNS resolver, to their local network.

1. **Traffic ingress:** Requests originating from local hosts, remote VPN clients, or Docker applications.
2. **Filtering and routing:** Traffic is routed through the selected proxy or VPN service and enters the internal Docker network.
3. **Filtering and resolution:** DNS requests are processed by Pi-hole and optionally DNSCrypt, while nftables enforces destination IP filtering.

Application services communicate through dedicated Docker networks.

The internal network provides connectivity between the proxy, VPN, DNS, and administrative services without requiring every service to expose its ports to the host or external networks.

The optional host-level nftables component provides an additional filtering layer outside Docker.

### Traffic Routing

Traffic can enter the Docker filtering network through one or more of the following services. Each service is optional and can be independently enabled or disabled.

| Name | Coverage | Speed | External reachability | NAT support | Client |
|---|---|---|---|---|---|
| Squid proxy | Partial | High | ❌ (must be exposed) | ❌ (requires static IP) | None |
| Tailscale | Full | Medium | ✅ (no port exposure normally required) | ✅ (VPN mesh supports NAT traversal) | App |
| OpenVPN | Full | High | ❌ (must be exposed) | ❌ (requires static IP or public endpoint) | App |

#### Squid Proxy

Squid provides an HTTP/HTTPS proxy entry point for applications that support proxy configuration. The proxy can be configured to accept connections only from explicitly authorized CIDR blocks and can restrict access to specific destination ports.

**Important:** To use this service, you must enable the proxy configuration on the client device or application. Applications that do not support proxy configuration, or that are not configured to use the proxy, may bypass it entirely. This is particularly common on mobile devices, where applications and privileged system processes may ignore the device-level proxy configuration altogether.

#### Tailscale Exit Node

The Tailscale component provides an exit node connected to the Tailscale VPN mesh. This technology can overcome many ISP-level CGNAT limitations and provide access to resources located behind firewalls or other restrictive network configurations.

Remote devices can install the Tailscale client and use this node as their internet exit point, allowing their traffic to enter the firewall infrastructure without requiring traditional inbound VPN connectivity or direct exposure of the host to the wider Internet.

**Important:** To use this service, you must register with the Tailscale administration console and generate an authentication token to provide during the Ansible deployment. The node may also require authorization through the Tailscale administration console. Once the exit node has been created, you must approve and enable its use through the Tailscale admin panel.

#### OpenVPN Server

The OpenVPN component provides a traditional VPN server for remote clients. The server image includes an Easy-RSA implementation and automatically manages the creation of the CA, server certificates, and Diffie-Hellman parameters during initial setup. Access control is performed by generating and revoking client `.ovpn` certificates using dedicated utility scripts packaged with the image.

OpenVPN requires a static, externally reachable IP address for the host, or an equivalent stable public endpoint.

**Important:** If you intend to use this configuration on a machine behind a domestic router, make sure your ISP can provide an externally reachable public IP address. You will also need to configure the appropriate port forwarding on your router. If your ISP uses CGNAT and cannot provide an externally reachable endpoint, you can use the Tailscale configuration instead, which relies on a VPN mesh rather than a traditional client-server connection.

### DNS Filtering and Resolution

DNS traffic entering the filtering network can be processed by Pi-hole, DNSCrypt, or both.

DNS requests are managed as follows, depending on the enabled components:

| Pihole | DnsCrypt | Resolution logic |
|---|---|---|
| ✅ | ✅ | Query routed to Pi-hole for filtering, then forwarded to DNSCrypt, which selects a suitable resolver. |
| ✅ | ❌ | Query routed to Pi-hole for filtering, then forwarded to one of the external resolvers specified in the Pi-hole configuration. |
| ❌ | ✅ | DNSCrypt forwards the request to a suitable resolver. No filtering is performed. |
| ❌ | ❌ | Query resolved using the host DNS configuration. No filtering is performed. |

#### Pi-hole

Pi-hole acts as the primary DNS filtering service.

It evaluates DNS requests against configured allowlists and blocklists before forwarding permitted requests to an upstream resolver. List configuration can be performed entirely through Ansible variables and supports both remote and locally maintained sources.

The administrative dashboard is accessible only through the administration homepage and protected by a password.

It is also possible to expose the DNS resolver port to make Pi-hole available to other authorized devices on the same local network.

#### DNSCrypt

DNSCrypt provides encrypted DNS forwarding between the firewall and external DNS resolvers. Instead of sending DNS queries directly to conventional upstream resolvers, DNSCrypt forwards requests to a selected server using supported encrypted DNS protocols such as DNS-over-HTTPS (DoH).

It is possible to expose the service to the local network. Local devices can then be configured to make use of DNSCrypt to encrypt DNS requests.

### Network level filtering

nftables provides network-level filtering directly on the Docker host.

The firewall uses IP blocklists to identify and filter traffic destined for unwanted or potentially malicious addresses.

Blocklists can be maintained using remote sources or custom local files. A dedicated Ansible task is available to collect and process the configured lists and generate the final nftables rule file.

### Administration and Monitoring

The deployment provides a static homepage acting as a central entry point for the firewall administration interfaces.

It exposes the following resources:

- Pi-hole admin dashboard
- Grafana dashboards
- High-level summary of installed components and configurations
- Link to the Tailscale control panel (external site)

## Installation

The project is designed for a Linux host capable of running Docker and Ansible. Internet connection is required for downloading Docker images.

Clone the repository and launch the setup script for initial setup:

```bash
git clone https://github.com/fborsani/integrated-firewall.git
cd integrated-firewall
chmod +x debian-fw-setup.sh
./debian-fw-setup.sh
```

The configuration is located in `ansible/vars/main.yaml`. You can edit the file directly or create a copy to maintain a separate configuration.

To run the installation, execute the following command from the repository root:

```bash
cd ansible
ansible-playbook ansible/site.yml
```

To run the playbook while referencing an external configuration file:

```bash
cd ansible
ansible-playbook ansible/site.yml -e "@<vars-file-path>.yml"
```