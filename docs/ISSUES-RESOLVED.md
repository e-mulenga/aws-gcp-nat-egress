# Issues resolved

| Issue | Resolution |
|---|---|
| A NAT route on a table shared with public subnets would break their internet gateway route | Plan-time guard: no target table may be associated with a public subnet or be the main table. |
| A second default route would silently replace the first | Guard refuses an existing default route that is not a NAT gateway (IPv4) or egress-only gateway (IPv6). |
| Cloud NAT created for all subnets by default | `LIST_OF_SUBNETWORKS` with exactly one private subnet in the chosen region; the plan fails if there are zero or several. |
| Alarm in one Region, SNS topic in another | The alarm is created only when the Landing Zone topic is in the NAT's own Region. |
| Re-plan after apply tripped the "default route exists" guard | The guard accepts an existing NAT or egress-only route (it is this stack's own). |
| NAT gateways do not carry IPv6 | Egress-only internet gateway on AWS; dual-stack subnet check on GCP. |
