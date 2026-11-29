variable "service_url" {
  description = "Base URL of the headless-unifi service API."
  type        = string
  default     = "http://headless-unifi.homelab.internal"
}

variable "api_token" {
  description = "Bearer token for the config API (also written into the config so the service keeps accepting it)."
  type        = string
  sensitive   = true
}

variable "master_secret" {
  description = "Master secret used to derive per-site/per-SSID keys (site key, syslog key, IAPP keys, mesh PSK)."
  type        = string
  sensitive   = true
}

variable "site" {
  description = "Site identity and hidden-SSID values."
  type = object({
    name         = string
    timezone     = string
    id           = string
    anon_id      = string
    anon_site_id = string
    element_ssid = string
    mesh_ssid    = string
  })
  default = {
    name         = "default"
    timezone     = "EST5EDT,M3.2.0,M11.1.0"
    id           = "6671fb8a165d201f1953271d"
    anon_id      = "c8749ac0-fddf-4f6d-a801-94f74e41b5f4"
    anon_site_id = "6367532a-c12b-4f28-be4a-64474dd4abed"
    element_ssid = "element-0000000000000000"
    mesh_ssid    = "vwire-0000000000000000"
  }
}

variable "mgmt" {
  description = "Controller URLs and management flags written into mgmt_cfg."
  type = object({
    inform_url         = string
    mgmt_url           = string
    stun_url           = string
    capability         = string
    selfrun_guest_mode = string
    led_enabled        = bool
    report_crash       = bool
    use_aes_gcm        = bool
  })
  default = {
    inform_url         = "http://unifi.sutliff.local:8080/inform"
    mgmt_url           = "https://unifi.sutliff.local:8443/manage/site/default"
    stun_url           = "stun://unifi.sutliff.local:3478/"
    capability         = "notif,notif-assoc-stat"
    selfrun_guest_mode = "pass"
    led_enabled        = true
    report_crash       = false
    use_aes_gcm        = true
  }
}

variable "wlans" {
  description = "Managed SSIDs keyed by SSID name. slot is the aaa.<slot> index in the templates."
  type = map(object({
    slot   = number
    hidden = bool
  }))
  default = {
    SutliffSecure   = { slot = 1, hidden = false }
    SutliffIOT      = { slot = 2, hidden = false }
    SutliffIsolated = { slot = 3, hidden = true }
    PaperTiger      = { slot = 7, hidden = false }
  }
}

variable "wlan_psks" {
  description = "SSID name -> WPA passphrase."
  type        = map(string)
  sensitive   = true
}

variable "access_points" {
  description = "Adopted APs and the template directory that matches their model/role."
  type = list(object({
    mac      = string
    name     = string
    model    = string
    template = string
  }))
  default = [
    {
      mac      = "e0:63:da:76:fa:5c"
      name     = "ap-mesh"
      model    = "UAP-AC-Lite"
      template = "uap-ac-lite-mesh"
    },
  ]
}

variable "ap_authkeys" {
  description = "AP MAC -> 32 hex inform authkey (x_authkey from the old controller DB)."
  type        = map(string)
  sensitive   = true
}

variable "ap_users" {
  description = "Local OS users written into system_cfg (name + password hash)."
  type = list(object({
    name     = string
    password = string
  }))
  sensitive = true
  default   = []
}

variable "radios" {
  description = "Radio overrides applied to radio.<index>."
  type = list(object({
    index     = number
    channel   = number
    ieee_mode = string
  }))
  default = [
    { index = 1, channel = 11, ieee_mode = "11nght20" },
    { index = 2, channel = 157, ieee_mode = "11naht80" },
  ]
}
