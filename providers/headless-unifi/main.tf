terraform {
  required_version = ">= 1.6"

  required_providers {
    restapi = {
      source  = "Mastercard/restapi"
      version = "~> 3.0"
    }
  }
}

# Desired state for the headless-unifi service. The service exposes a
# single-document config API; this adapter POSTs the whole document and keeps
# the remote object as `site`. Drift on the server side is ignored because the
# API redacts secrets; changes are driven from here.

locals {
  ssids = [
    for name, w in var.wlans : {
      slot       = w.slot
      ssid       = name
      passphrase = lookup(var.wlan_psks, name, "")
      hidden     = w.hidden
    }
  ]

  devices = [
    for ap in var.access_points : {
      mac     = ap.mac
      name    = ap.name
      model   = ap.model
      authkey = lookup(var.ap_authkeys, ap.mac, "")

      system_template_inline = file("${path.module}/templates/${ap.template}/system.cfg")
      mgmt_template_inline   = file("${path.module}/templates/${ap.template}/mgmt.cfg")

      users = var.ap_users
    }
  ]

  config = {
    id            = "site"
    api           = { token = var.api_token }
    site          = var.site
    mgmt          = var.mgmt
    master_secret = var.master_secret
    devices       = local.devices
    ssids         = local.ssids
    radios        = var.radios
  }
}

provider "restapi" {
  uri     = var.service_url
  headers = { Authorization = "Bearer ${var.api_token}" }
}

resource "restapi_object" "unifi" {
  path      = "/api/config"
  object_id = "site"
  data      = jsonencode(local.config)

  # The API redacts secret fields on read; desired state lives in this repo.
  ignore_all_server_changes = true
}

output "revision" {
  value     = try(jsondecode(restapi_object.unifi.api_response).revision, null)
  sensitive = true
}
