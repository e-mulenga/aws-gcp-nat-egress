# Audit and monitoring

- **Audit:** CloudTrail and the GCP audit sinks are Landing Zone services; route and gateway changes appear there.
- **AWS alarm:** `ErrorPortAllocation` greater than 0 for five minutes goes to the Landing Zone alert topic (when the topic is in the NAT's Region).
- **GCP alert:** `dropped_sent_packets_count` with reason `OUT_OF_RESOURCES` goes to the Landing Zone ops channel.
- **Logs:** Cloud NAT logs errors by default (`gcp_nat_log_filter`); VPC flow logs and DNS logs are Landing Zone options and are the right place to see what leaves the network.
- **Cost:** tag-based cost reports use the `Project`, `Environment`, `Owner` and `CostCenter` tags.
