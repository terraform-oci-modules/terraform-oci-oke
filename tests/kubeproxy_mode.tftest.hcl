################################################################################
# Mock unit tests for the kube-proxy nftables version check.
#
# kube-proxy nftables mode is GA from Kubernetes 1.33. Each pool's resolved
# kubernetes_version (per-pool override or cluster version) is checked by a
# precondition in modules/node-pool and modules/self-managed-node-pool, so an
# older pool fails at plan time instead of booting nodes whose Services break.
################################################################################

mock_provider "oci" {}

variables {
  name                 = "np"
  compartment_id       = "ocid1.compartment.oc1..aaaaaaaaunit"
  image_id             = "ocid1.image.oc1..aaaaaaaaunit"
  availability_domains = ["AD-1"]
  subnet_id            = "ocid1.subnet.oc1..aaaaaaaaunit"
  kubeproxy_mode       = "nftables"
}

# --- Managed node pool ---------------------------------------------------------

run "managed_pool_accepts_nftables_on_1_33" {
  command = plan
  module { source = "./modules/node-pool" }
  variables {
    cluster_id         = "ocid1.cluster.oc1..aaaaaaaaunit"
    cni_type           = "flannel"
    cluster_type       = "enhanced"
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.33.1"
  }

  assert {
    condition     = oci_containerengine_node_pool.managed[0].node_metadata["oke-kubeproxy-proxy-mode"] == "nftables"
    error_message = "nftables must reach node_metadata on Kubernetes 1.33"
  }
}

run "managed_pool_rejects_nftables_before_1_33" {
  command = plan
  module { source = "./modules/node-pool" }
  variables {
    cluster_id         = "ocid1.cluster.oc1..aaaaaaaaunit"
    cni_type           = "flannel"
    cluster_type       = "enhanced"
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.32.4"
  }

  expect_failures = [oci_containerengine_node_pool.managed]
}

run "autoscaled_pool_rejects_nftables_before_1_33" {
  command = plan
  module { source = "./modules/node-pool" }
  variables {
    cluster_id         = "ocid1.cluster.oc1..aaaaaaaaunit"
    cni_type           = "flannel"
    cluster_type       = "enhanced"
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.30.1"
    autoscale          = true
  }

  expect_failures = [oci_containerengine_node_pool.autoscaled]
}

run "managed_pool_allows_iptables_before_1_33" {
  command = plan
  module { source = "./modules/node-pool" }
  variables {
    cluster_id         = "ocid1.cluster.oc1..aaaaaaaaunit"
    cni_type           = "flannel"
    cluster_type       = "enhanced"
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.30.1"
    kubeproxy_mode     = "iptables"
  }

  assert {
    condition     = oci_containerengine_node_pool.managed[0].node_metadata["oke-kubeproxy-proxy-mode"] == "iptables"
    error_message = "the version check must only apply to nftables"
  }
}

# --- Self-managed node pool ----------------------------------------------------

run "self_managed_pool_accepts_nftables_on_1_37" {
  command = plan
  module { source = "./modules/self-managed-node-pool" }
  variables {
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.37.1"
  }

  assert {
    condition     = oci_core_instance_configuration.this.instance_details[0].launch_details[0].metadata["oke-kubeproxy-proxy-mode"] == "nftables"
    error_message = "nftables must reach the instance configuration metadata on Kubernetes 1.37"
  }
}

run "self_managed_pool_rejects_nftables_before_1_33" {
  command = plan
  module { source = "./modules/self-managed-node-pool" }
  variables {
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.31.10"
  }

  expect_failures = [oci_core_instance_configuration.this]
}

run "managed_pool_node_metadata_override_skips_nftables_check" {
  command = plan
  module { source = "./modules/node-pool" }
  variables {
    cluster_id         = "ocid1.cluster.oc1..aaaaaaaaunit"
    cni_type           = "flannel"
    cluster_type       = "enhanced"
    shape              = "VM.Standard.E4.Flex"
    kubernetes_version = "v1.30.1"
    node_metadata      = { "oke-kubeproxy-proxy-mode" = "iptables" }
  }

  assert {
    condition     = oci_containerengine_node_pool.managed[0].node_metadata["oke-kubeproxy-proxy-mode"] == "iptables"
    error_message = "a per-pool node_metadata override must win over the module-wide kubeproxy_mode"
  }
}
