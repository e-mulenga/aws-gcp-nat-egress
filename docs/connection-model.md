# Connection model

![NAT traffic flows](../architecture/diagrams/nat-traffic-flows.png)

| Direction | AWS | GCP |
|---|---|---|
| IPv4 out | private subnet, route `0.0.0.0/0`, NAT gateway in a public subnet, internet gateway | private subnet, Cloud NAT, internet |
| IPv6 out | route `::/0`, egress-only internet gateway | dual-stack subnet with external IPv6 (no NAT) |
| In from the internet | not possible (replies only) | not possible through NAT |
| To the other cloud | HTTPS over the internet with federated identity | HTTPS over the internet with federated identity |

No VPN or Interconnect is created. The identity side is in the trust federation repository; this repository only provides the network path.
