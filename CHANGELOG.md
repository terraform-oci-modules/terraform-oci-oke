# Changelog

All notable changes to this project will be documented in this file.

## [0.5.3](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.5.2...v0.5.3) (2026-12-31)

### Bug Fixes

* Keep cluster outputs known when a control plane NSG is added ([#17](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/17)) ([98de4de](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/98de4de32067cc010e03cd63dd26441d79e34da3))

## [0.5.2](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.5.1...v0.5.2) (2026-12-28)

### Bug Fixes

* Keep node pools when a control plane NSG is added ([#16](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/16)) ([6b6de42](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/6b6de42fbbbd3923f85e8d4f35084500a9801fc2))

## [0.5.1](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.5.0...v0.5.1) (2026-12-22)

### Bug Fixes

* Leave the deprecated node_image_* attributes out of the node_pools output ([#13](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/13)) ([ac5f57e](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/ac5f57ed189c7e69de1b2fcf4e7e6429c9121b00))

## [0.5.0](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.4.1...v0.5.0) (2026-12-21)

### Features

* Allow nftables kube-proxy mode and move examples to Kubernetes v1.37.1 ([#10](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/10)) ([558d580](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/558d58096fc0fec6273063e0f9aa3b27e34a2b50))

## [0.4.1](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.4.0...v0.4.1) (2026-11-12)

### Bug Fixes

* Republish 0.4.0 so the Terraform Registry can download it ([#8](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/8)) ([6aad0d2](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/6aad0d240cf9b0b2bd0fc51e8c0582f34a0b641e))

## [0.4.0](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.3.0...v0.4.0) (2026-10-18)

### Features

* Lift the provider cap, add virtual node pool cycling and node pool placement and ZPR attributes ([#7](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/7)) ([8f977e3](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/8f977e319aa696502b7fa3fc8afc28a91dfb818a))

## [0.3.0](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.2.0...v0.3.0) (2026-08-22)

### Features

* Add control-plane logging ([#6](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/6)) ([ca92fe3](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/ca92fe3d9049398ba68747664ab0213894586415))

## [0.2.0](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.1.1...v0.2.0) (2026-08-21)

### Features

* Add cluster CIDR/IP family outputs, network_launch_type, force_node_action, and configurable pool timeouts ([#2](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/2)) ([04d8116](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/04d8116180d9352db4782687ff01c0a55a0e8d80))

## [0.1.1](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.1.0...v0.1.1) (2026-08-15)

### Bug Fixes

* Node_cycling requires enhanced cluster, correct maximum_unavailable default ([#1](https://github.com/terraform-oci-modules/terraform-oci-oke/issues/1)) ([14152ca](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/14152cad668aaac0bcf13f310d712336132e43c0))

## [0.1.0](https://github.com/terraform-oci-modules/terraform-oci-oke/compare/v0.0.0...v0.1.0) (2026-08-12)

### Features

* initial implementation ([7a48b80](https://github.com/terraform-oci-modules/terraform-oci-oke/commit/7a48b80261f2e8ce80cb026626b15df33024e377))
