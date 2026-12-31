################################################################################
# Mock unit tests: fast, free, no real OCI resources.
#
# Exercises input->config mappings and the recommended-NSG-ruleset logic against
# the module root with a mocked OCI provider (command = plan). Run on its own:
#   terraform test -filter=tests/unit_mappings.tftest.hcl
################################################################################

mock_provider "oci" {
  mock_data "oci_identity_availability_domains" {
    defaults = {
      availability_domains = [
        { name = "AD-1", id = "ocid1.availabilitydomain.mock.AD-1", compartment_id = "ocid1.tenancy.mock" },
        { name = "AD-2", id = "ocid1.availabilitydomain.mock.AD-2", compartment_id = "ocid1.tenancy.mock" },
        { name = "AD-3", id = "ocid1.availabilitydomain.mock.AD-3", compartment_id = "ocid1.tenancy.mock" },
      ]
    }
  }

  mock_data "oci_core_services" {
    defaults = {
      services = [{
        cidr_block  = "all-iad-services-in-oracle-services-network"
        description = "All IAD Services In Oracle Services Network"
        id          = "ocid1.service.oc1.iad.mock"
        name        = "All IAD Services In Oracle Services Network"
      }]
    }
  }

  mock_data "oci_containerengine_node_pool_option" {
    defaults = {
      sources = [{
        image_id    = "ocid1.image.oc1..aaaaaaaaoke"
        source_name = "Oracle-Linux-8-OKE-1.30.1-100"
        source_type = "IMAGE"
      }]
    }
  }

  mock_data "oci_containerengine_addon_options" {
    defaults = {
      addon_options = [
        { name = "CertManager", addon_group = "", addon_schema_version = "", defined_tags = {}, description = "",
        freeform_tags = {}, is_essential = false, state = "", system_tags = {}, time_created = "", versions = [] },
        { name = "KubernetesMetricsServer", addon_group = "", addon_schema_version = "", defined_tags = {}, description = "",
        freeform_tags = {}, is_essential = false, state = "", system_tags = {}, time_created = "", versions = [] },
      ]
    }
  }

  mock_resource "oci_containerengine_cluster" {
    defaults = {
      endpoints = [{
        ipv6endpoint          = ""
        kubernetes            = ""
        private_endpoint      = "10.0.0.10:6443"
        public_endpoint       = ""
        vcn_hostname_endpoint = ""
      }]
    }
  }

  mock_data "oci_containerengine_cluster_kube_config" {
    defaults = {
      content = ""
    }
  }
}

variables {
  compartment_id          = "ocid1.compartment.oc1..aaaaaaaaunit"
  vcn_id                  = "ocid1.vcn.oc1..aaaaaaaaunit"
  control_plane_subnet_id = "ocid1.subnet.oc1..aaaaaaaacp"
  service_lb_subnet_id    = "ocid1.subnet.oc1..aaaaaaaalb"
  worker_subnet_id        = "ocid1.subnet.oc1..aaaaaaaawk"
  kubernetes_version      = "v1.30.1"
}

# --- Cluster config mappings -------------------------------------------------

run "cluster_type_enhanced_maps_to_api_enum" {
  command = plan

  variables {
    cluster_type = "enhanced"
  }

  assert {
    condition     = oci_containerengine_cluster.this[0].type == "ENHANCED_CLUSTER"
    error_message = "cluster_type = enhanced must map to ENHANCED_CLUSTER"
  }
}

run "cni_flannel_maps_to_api_enum" {
  command = plan

  assert {
    condition     = oci_containerengine_cluster.this[0].cluster_pod_network_options[0].cni_type == "FLANNEL_OVERLAY"
    error_message = "cni_type = flannel must map to FLANNEL_OVERLAY"
  }
}

run "enable_ipv6_adds_dual_stack" {
  command = plan

  variables {
    enable_ipv6 = true
  }

  assert {
    condition     = contains(oci_containerengine_cluster.this[0].options[0].ip_families, "IPv6")
    error_message = "enable_ipv6 must add IPv6 to the cluster ip_families"
  }
}

# --- Recommended NSG ruleset -------------------------------------------------

run "recommended_worker_rules_generated_when_enabled" {
  command = plan

  variables {
    create_worker_nsg                   = true
    worker_nsg_enable_recommended_rules = true
  }

  assert {
    condition     = contains(keys(oci_core_network_security_group_security_rule.worker_recommended), "egress-osn")
    error_message = "recommended worker ruleset must include the OSN egress rule"
  }

  assert {
    condition     = contains(keys(oci_core_network_security_group_security_rule.worker_recommended), "ingress-icmp")
    error_message = "recommended worker ruleset must include the ICMP path-discovery ingress rule"
  }

  assert {
    condition     = contains(keys(oci_core_network_security_group_security_rule.worker_recommended), "egress-internet")
    error_message = "recommended worker ruleset must include the internet egress rule by default"
  }
}

run "recommended_worker_rules_suppressed_when_disabled" {
  command = plan

  variables {
    create_worker_nsg                   = true
    worker_nsg_enable_recommended_rules = false
  }

  assert {
    condition     = length(oci_core_network_security_group_security_rule.worker_recommended) == 0
    error_message = "recommended worker rules must be empty when the flag is off"
  }
}

run "internet_egress_can_be_dropped" {
  command = plan

  variables {
    create_worker_nsg            = true
    worker_allow_internet_egress = false
  }

  assert {
    condition     = !contains(keys(oci_core_network_security_group_security_rule.worker_recommended), "egress-internet")
    error_message = "worker_allow_internet_egress = false must drop the internet egress rule"
  }
}

run "control_plane_allowed_cidrs_open_apiserver" {
  command = plan

  variables {
    create_control_plane_nsg    = true
    control_plane_allowed_cidrs = ["203.0.113.0/24"]
  }

  assert {
    condition     = contains(keys(oci_core_network_security_group_security_rule.control_plane_recommended), "ingress-apiserver-203.0.113.0/24")
    error_message = "control_plane_allowed_cidrs must produce a 6443 ingress rule per CIDR"
  }
}

# --- Per-pool node_metadata (B3) wiring --------------------------------------

run "managed_pool_accepts_per_pool_node_metadata" {
  command = plan

  variables {
    worker_metadata = { global = "g" }
    node_pools = {
      app = {
        shape         = "VM.Standard.E4.Flex"
        node_metadata = { pool = "p" }
      }
    }
  }

  # Reaching the assert proves node_pools accepts node_metadata (type-checked)
  # and that node-pools.tf merges it with the global map without a plan error.
  assert {
    condition     = var.node_pools["app"].node_metadata["pool"] == "p"
    error_message = "node_pools must expose a per-pool node_metadata map"
  }
}

run "node_pools_output_leaves_out_deprecated_image_attributes" {
  command = apply

  variables {
    node_pools = {
      app = { shape = "VM.Standard.E4.Flex" }
    }
  }

  assert {
    condition     = length(setintersection(keys(output.node_pools["app"]), ["node_image_id", "node_image_name"])) == 0
    error_message = "the node_pools output must leave out the provider's deprecated node_image_* attributes"
  }
}

# --- Typed rule / OIDC inputs ----------------------------------------------

run "typed_worker_ingress_rule_maps_to_resource" {
  command = plan

  variables {
    create_worker_nsg = true
    worker_nsg_ingress_rules = {
      https = {
        protocol    = "6"
        source      = "10.0.0.0/16"
        tcp_options = { min = 443, max = 443 }
      }
    }
  }

  assert {
    condition     = oci_core_network_security_group_security_rule.worker_ingress["https"].source_type == "CIDR_BLOCK"
    error_message = "source_type must default to CIDR_BLOCK"
  }

  assert {
    condition     = oci_core_network_security_group_security_rule.worker_ingress["https"].tcp_options[0].destination_port_range[0].min == 443
    error_message = "tcp_options.min must map to destination_port_range.min"
  }
}

run "typed_oidc_config_maps_required_claims" {
  command = plan

  variables {
    enable_oidc_token_auth = true
    oidc_token_authentication_config = {
      issuer_url      = "https://issuer.example.com"
      client_id       = "oke"
      required_claims = [{ key = "aud", value = "oke" }]
    }
  }

  assert {
    condition     = oci_containerengine_cluster.this[0].options[0].open_id_connect_token_authentication_config[0].issuer_url == "https://issuer.example.com"
    error_message = "issuer_url must reach the cluster OIDC config"
  }

  assert {
    condition     = oci_containerengine_cluster.this[0].options[0].open_id_connect_token_authentication_config[0].required_claims[0].key == "aud"
    error_message = "required_claims must map to required_claims blocks"
  }
}

# --- Virtual node pool cycling -----------------------------------------------

run "virtual_pool_node_cycling_reaches_resource" {
  command = plan

  variables {
    cluster_type  = "enhanced"
    cni_type      = "npn"
    pod_subnet_id = "ocid1.subnet.oc1..aaaaaaaapod"
    virtual_node_pools = {
      vnp = {
        node_cycling = { enabled = true, maximum_surge = "2" }
      }
    }
  }

  assert {
    condition     = output.virtual_node_pools["vnp"].virtual_node_pool_cycling_details[0].maximum_surge == "2"
    error_message = "virtual_node_pools[*].node_cycling must reach virtual_node_pool_cycling_details"
  }
  assert {
    condition     = output.virtual_node_pools["vnp"].virtual_node_pool_cycling_details[0].maximum_unavailable == "0"
    error_message = "maximum_unavailable must default to OCI's 0"
  }
}

run "virtual_pool_node_cycling_rejects_bad_value" {
  command = plan

  variables {
    cluster_type  = "enhanced"
    cni_type      = "npn"
    pod_subnet_id = "ocid1.subnet.oc1..aaaaaaaapod"
    virtual_node_pools = {
      vnp = {
        node_cycling = { enabled = true, maximum_unavailable = "-1" }
      }
    }
  }

  expect_failures = [var.virtual_node_pools]
}

# --- Placement and ZPR attributes ---------------------------------------------

# command = apply: the node pool output is unknown at plan time under the mock.
run "node_pool_placement_and_zpr_reach_resource" {
  command = apply

  variables {
    cluster_type = "enhanced"
    node_pools = {
      gpu = {
        shape                = "BM.GPU.H100.8"
        availability_domains = [1]
        compute_cluster_id   = "ocid1.computecluster.oc1..aaaaaaaaunit"
        host_group_id        = "ocid1.computehostgroup.oc1..aaaaaaaaunit"
        security_attributes  = { "oracle-zpr.sensitivity.value" = "low" }
      }
    }
  }

  assert {
    condition     = output.node_pools["gpu"].node_config_details[0].compute_cluster_id == "ocid1.computecluster.oc1..aaaaaaaaunit"
    error_message = "node_pools[*].compute_cluster_id must reach node_config_details"
  }
  assert {
    condition     = one([for p in output.node_pools["gpu"].node_config_details[0].placement_configs : p.host_group_id]) == "ocid1.computehostgroup.oc1..aaaaaaaaunit"
    error_message = "node_pools[*].host_group_id must reach placement_configs"
  }
  assert {
    condition     = output.node_pools["gpu"].primary_vnic[0].security_attributes["oracle-zpr.sensitivity.value"] == "low"
    error_message = "node_pools[*].security_attributes must reach the primary VNIC"
  }
}

run "control_plane_security_attributes_reach_endpoint" {
  command = plan

  variables {
    control_plane_security_attributes = { "oracle-zpr.sensitivity.value" = "low" }
  }

  assert {
    condition     = oci_containerengine_cluster.this[0].endpoint_config[0].security_attributes["oracle-zpr.sensitivity.value"] == "low"
    error_message = "control_plane_security_attributes must reach endpoint_config"
  }
}

run "cert_manager_installs_before_other_addons" {
  command = plan

  variables {
    cluster_type = "enhanced"
    addons = {
      CertManager             = {}
      KubernetesMetricsServer = {}
    }
  }

  # KubernetesMetricsServer fails to install without CertManager, so CertManager
  # is its own resource and the other add-ons depend on it.
  assert {
    condition     = keys(oci_containerengine_addon.primary) == ["CertManager"]
    error_message = "CertManager must be created by the primary addon resource"
  }
  assert {
    condition     = keys(oci_containerengine_addon.this) == ["KubernetesMetricsServer"]
    error_message = "other add-ons must be created by the secondary addon resource"
  }
  assert {
    condition     = keys(output.cluster_addons) == ["CertManager", "KubernetesMetricsServer"]
    error_message = "the cluster_addons output must include both resources"
  }
}

# --- kube-proxy mode -----------------------------------------------------------

# command = apply: the node pool output is unknown at plan time under the mock.
run "kubeproxy_mode_nftables_reaches_node_metadata" {
  command = apply

  variables {
    kubernetes_version = "v1.37.1"
    kubeproxy_mode     = "nftables"
    node_pools = {
      app = {
        shape = "VM.Standard.E4.Flex"
      }
    }
  }

  assert {
    condition     = output.node_pools["app"].node_metadata["oke-kubeproxy-proxy-mode"] == "nftables"
    error_message = "kubeproxy_mode = \"nftables\" must reach the node pool's oke-kubeproxy-proxy-mode metadata"
  }
}

run "kubeproxy_mode_rejects_unknown_value" {
  command = plan

  variables {
    kubeproxy_mode = "userspace"
  }

  expect_failures = [var.kubeproxy_mode]
}

# --- Node pools survive an NSG created in the same apply -----------------------

run "cluster_with_node_pool" {
  command = apply # the next run plans a change to it

  variables {
    node_pools = {
      np = { shape = "VM.Standard.E4.Flex", ocpus = 1, memory = 8, size = 1, image_id = "ocid1.image.oc1..aaaaaaaaunit" }
    }
  }
}

# The new NSG's ID is unknown during the plan. The cluster ID must stay known:
# otherwise every node pool is replaced.
# An assertion cannot be evaluated, and fails, when its value is unknown.
run "new_control_plane_nsg_keeps_node_pools" {
  command = plan

  variables {
    create_control_plane_nsg = true
    node_pools = {
      np = { shape = "VM.Standard.E4.Flex", ocpus = 1, memory = 8, size = 1, image_id = "ocid1.image.oc1..aaaaaaaaunit" }
    }
  }

  assert {
    condition     = output.cluster_id != ""
    error_message = "The cluster ID must stay known when a control plane NSG is added."
  }

  assert {
    condition     = output.apiserver_private_host == "10.0.0.10"
    error_message = "The private API host must stay known when a control plane NSG is added."
  }

  assert {
    condition     = output.cluster_endpoints.private_endpoint == "10.0.0.10:6443"
    error_message = "cluster_endpoints must stay known when a control plane NSG is added."
  }

  assert {
    condition = alltrue([
      output.cluster_name != "",
      output.cluster_kubernetes_version == "v1.30.1",
      output.cluster_state != "",
      output.cluster_service_cidr != "",
      length(output.cluster_ip_families) > 0,
      output.cluster_oidc_discovery_endpoint != "",
    ])
    error_message = "The cluster outputs must stay known when a control plane NSG is added."
  }
}
