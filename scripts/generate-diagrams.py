#!/usr/bin/env python3
"""Generate architecture/diagrams/*.png (pip install diagrams; needs graphviz `dot`).

Colour convention:
  blue  = consumed from a Landing Zone (read via remote state, never recreated)
  amber = created by this repository
  green = disaster recovery
  grey  = GCP side of a mixed diagram
"""
import os

from diagrams import Cluster, Diagram, Edge
from diagrams.aws.compute import EC2
from diagrams.aws.management import Cloudwatch, Organizations
from diagrams.aws.network import InternetGateway, NATGateway, PrivateSubnet, PublicSubnet, RouteTable, VPC
from diagrams.gcp.compute import ComputeEngine, KubernetesEngine
from diagrams.gcp.network import NAT, Router, VPC as GcpVpc
from diagrams.gcp.operations import Monitoring
from diagrams.onprem.client import User
from diagrams.onprem.network import Internet

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "architecture", "diagrams")
os.makedirs(OUT, exist_ok=True)
LZ = {"bgcolor": "#E8F0FE", "pencolor": "#1A73E8", "style": "rounded", "fontsize": "13"}
NEW = {"bgcolor": "#FFF4E0", "pencolor": "#FF9900", "style": "rounded", "fontsize": "13"}
DR = {"bgcolor": "#EAF7EA", "pencolor": "#2E7D32", "style": "rounded", "fontsize": "13"}
GCP = {"bgcolor": "#F1F3F4", "pencolor": "#5F6368", "style": "rounded", "fontsize": "13"}
G = {"fontsize": "20", "pad": "0.5", "nodesep": "0.9", "ranksep": "1.1"}
V4 = {"color": "#1A73E8", "fontsize": "11"}
V6 = {"color": "#7B1FA2", "fontsize": "11"}
OK = {"color": "#2E7D32", "fontsize": "11"}


def d(name, title, direction="LR"):
    return Diagram(title, filename=os.path.join(OUT, name), show=False, direction=direction, graph_attr=G, outformat="png")


# 1 - executive view
with d("executive-architecture", "Controlled internet egress: one NAT per cloud, per environment", direction="LR"):
    net = Internet("Internet")
    with Cluster("AWS Landing Zone VPC (consumed)", graph_attr=LZ):
        pub = PublicSubnet("One public subnet\n(internet gateway route)")
        priv = PrivateSubnet("Private subnets")
    with Cluster("Created on AWS", graph_attr=NEW):
        nat = NATGateway("NAT gateway + Elastic IP\n(IPv4)")
        eg = InternetGateway("Egress-only gateway\n(IPv6)")
    with Cluster("GCP Landing Zone VPC (consumed)", graph_attr=GCP):
        gsub = GcpVpc("One private subnet")
    with Cluster("Created on GCP", graph_attr=NEW):
        gnat = NAT("Cloud Router +\nCloud NAT (IPv4)")
    priv >> Edge(label="0.0.0.0/0", **V4) >> nat >> pub >> net
    priv >> Edge(label="::/0", **V6) >> eg >> net
    gsub >> Edge(label="IPv4", **V4) >> gnat >> net

# 2 - Landing Zone integration
with d("landing-zone-integration", "Landing Zone integration: consumed vs created"):
    with Cluster("AWS Landing Zone (consumed)", graph_attr=LZ):
        a1 = VPC("VPC id,\nIPv6 CIDR (if any)")
        a2 = PublicSubnet("Public subnets and\nroute tables")
        a3 = RouteTable("Private route tables")
        a4 = Cloudwatch("Alert topic")
    with Cluster("GCP Landing Zone Lite (consumed)", graph_attr=LZ):
        g1 = GcpVpc("VPC, private subnet\nof the chosen region")
        g2 = Monitoring("Ops channel")
    with Cluster("Created here", graph_attr=NEW):
        n1 = NATGateway("NAT gateway + EIP")
        n2 = RouteTable("Default routes added\nto the private tables")
        n3 = Router("Cloud Router + NAT")
        n4 = Cloudwatch("Alarms")
    a2 >> n1
    a1 >> n1
    a3 >> n2
    n1 >> n2
    g1 >> n3
    a4 >> n4
    g2 >> n4

# 3 - traffic flows
with d("nat-traffic-flows", "Outbound traffic flows"):
    with Cluster("AWS private subnet", graph_attr=LZ):
        w = EC2("Workload")
    with Cluster("AWS (created)", graph_attr=NEW):
        nat = NATGateway("NAT gateway\n(source NAT to the EIP)")
        eg = InternetGateway("Egress-only gateway")
    with Cluster("GCP private subnet", graph_attr=GCP):
        gw = ComputeEngine("VM or GKE node/pod")
    with Cluster("GCP (created)", graph_attr=NEW):
        gnat = NAT("Cloud NAT\n(dynamic ports)")
    net = Internet("Internet")
    w >> Edge(label="IPv4", **V4) >> nat >> net
    w >> Edge(label="IPv6", **V6) >> eg >> net
    gw >> Edge(label="IPv4", **V4) >> gnat >> net
    net >> Edge(label="replies only", style="dashed") >> nat

# 4 - security
with d("security-architecture", "Security: outbound only, scoped to the right subnets", direction="TB"):
    with Cluster("Guards that stop the plan", graph_attr=NEW):
        s1 = RouteTable("Route tables must not be\nassociated with public subnets\nor be the main table")
        s2 = RouteTable("No existing default route\nof another kind is replaced")
        s3 = RouteTable("Only Landing Zone private\n(and database) subnets\ngain egress")
    with Cluster("Result", graph_attr=NEW):
        r1 = NATGateway("No inbound path from the internet:\nNAT replies only,\nIPv6 egress-only")
        r2 = NAT("Cloud NAT serves one subnet\nvia LIST_OF_SUBNETWORKS")
    s1 >> r1
    s2 >> r1
    s3 >> r2

# 5 - network connectivity
with d("network-connectivity", "Network connectivity: where each NAT sits", direction="TB"):
    net = Internet("Internet")
    with Cluster("AWS VPC (Landing Zone)", graph_attr=LZ):
        with Cluster("Public subnet (one)", graph_attr=NEW):
            nat = NATGateway("NAT gateway")
        igw = InternetGateway("Internet gateway\n(Landing Zone)")
        with Cluster("Private subnets", graph_attr=LZ):
            ps = PrivateSubnet("Routes 0.0.0.0/0 to NAT\n::/0 to egress-only")
    with Cluster("GCP VPC (Landing Zone)", graph_attr=GCP):
        with Cluster("Private subnet (one region)", graph_attr=LZ):
            gs = GcpVpc("Primary and secondary\nranges")
        gnat = NAT("Cloud NAT")
    ps >> nat >> igw >> net
    gs >> gnat >> net

# 6 - DR and resilience
with d("dr-resilience", "Resilience: one NAT, placed in primary or DR, never both"):
    with Cluster("Primary: af-south-1 and africa-south1", graph_attr=NEW):
        p1 = NATGateway("NAT in one\nAvailability Zone")
        p2 = NAT("Cloud NAT\n(regional, managed)")
    with Cluster("DR: eu-west-1 and europe-west1", graph_attr=DR):
        d1 = NATGateway("Same stack with\n*_nat_placement = dr")
        d2 = NAT("Same stack with\n*_nat_placement = dr")
    p1 >> Edge(label="switch placement,\napply", **OK) >> d1
    p2 >> Edge(label="switch placement,\napply", **OK) >> d2

# 7 - regional placement
with d("regional-placement", "Regional placement (one NAT per cloud, per environment)"):
    with Cluster("AWS", graph_attr=NEW):
        with Cluster("af-south-1 (primary)", graph_attr=NEW):
            r1 = NATGateway("NAT gateway")
        with Cluster("eu-west-1 (DR)", graph_attr=DR):
            r2 = NATGateway("only if placement = dr")
        with Cluster("us-east-1 (Landing Zone global)", graph_attr=LZ):
            r3 = Organizations("not used here")
    with Cluster("Google Cloud", graph_attr=GCP):
        with Cluster("africa-south1 (primary)", graph_attr=NEW):
            q1 = NAT("Cloud NAT")
        with Cluster("europe-west1 (DR)", graph_attr=DR):
            q2 = NAT("only if placement = dr")
    r1 >> Edge(style="dotted") >> r2
    q1 >> Edge(style="dotted") >> q2

# 8 - IPv6
with d("ipv6-egress", "IPv4 and IPv6 egress on both clouds", direction="TB"):
    with Cluster("AWS", graph_attr=NEW):
        a4 = NATGateway("IPv4: NAT gateway\n(IPv4 only)")
        a6 = InternetGateway("IPv6: egress-only\ninternet gateway")
        a64 = NATGateway("Optional NAT64:\n64:ff9b::/96 to NAT\n(needs DNS64 on subnets)")
    with Cluster("GCP", graph_attr=GCP):
        g4 = NAT("IPv4: Cloud NAT\n(IPv4 only)")
        g6 = GcpVpc("IPv6: dual-stack subnet\nwith external IPv6\n(Landing Zone owns it)")
    a4 >> Edge(**V4) >> a64
    a6 >> Edge(**V6) >> a64
    g4 >> Edge(**V4) >> g6
