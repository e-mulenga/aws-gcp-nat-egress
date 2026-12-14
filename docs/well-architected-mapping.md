# Well-Architected mapping

Frameworks checked 2026-12-14: the AWS Well-Architected Framework (release notes entry of 2026-11-16: content consolidated into one framework with Cloud Foundations and Cloud Workloads) and the Google Cloud Well-Architected Framework (six pillars, including sustainability). The AWS release-notes copy I could read was retrieved on 2026-12-08.

| Pillar or area | How this project responds |
|---|---|
| Operational excellence | Scripted on and off, runbook, guards that stop unsafe plans, outputs that prove what was changed |
| Security | Outbound only, scoped to chosen subnets, refuses unsafe route tables, egress-only IPv6, no inbound path |
| Reliability | Documented single-zone trade-off, regional Cloud NAT, DR placement switch, port-exhaustion alarms |
| Performance | Dynamic port allocation, alarms for port errors |
| Cost optimisation | Count switches, one NAT per cloud, costs documented per hour and per month, errors-only logging |
| Sustainability | Not running idle infrastructure: switch off when not needed |
| Cloud Foundations (AWS) | Consumes the Landing Zones, creates only what they omit |
