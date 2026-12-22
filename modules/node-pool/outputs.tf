locals {
  # Leaves out the provider's deprecated node_image_* attributes: passing them on made every plan warn.
  node_pool = try(
    { for k, v in oci_containerengine_node_pool.autoscaled[0] : k => v if !contains(["node_image_id", "node_image_name"], k) },
    { for k, v in oci_containerengine_node_pool.managed[0] : k => v if !contains(["node_image_id", "node_image_name"], k) },
    null,
  )
}

output "id" {
  description = "OCID of the node pool."
  value       = try(local.node_pool.id, null)
}

output "name" {
  description = "Name of the node pool."
  value       = try(local.node_pool.name, null)
}

output "node_pool" {
  description = "All attributes of the node pool, except the provider's deprecated node_image_id and node_image_name."
  value       = local.node_pool
}
