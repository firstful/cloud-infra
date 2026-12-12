# Imported existing Static Web Apps (Free). No repository link configured.
resource "azurerm_static_web_app" "are_we_fcked" {
  name                = "are-we-fcked"
  resource_group_name = azurerm_resource_group.are_we_fcked.name
  location            = azurerm_resource_group.are_we_fcked.location
  sku_tier            = "Free"
  sku_size            = "Free"
}

resource "azurerm_static_web_app" "sutliff_dashboard" {
  name                = "sutliff-dashboard"
  resource_group_name = azurerm_resource_group.sutliff_dashboard.name
  location            = azurerm_resource_group.sutliff_dashboard.location
  sku_tier            = "Free"
  sku_size            = "Free"

  # Live settings imported from Azure. Values are supplied via variables
  # (never commit secrets); see README.md.
  app_settings = var.sutliff_dashboard_app_settings
}

# Imported existing custom domains (Ready).
resource "azurerm_static_web_app_custom_domain" "arewefucked_xyz" {
  static_web_app_id = azurerm_static_web_app.are_we_fcked.id
  domain_name       = "arewefucked.xyz"
  # Already-Ready domain imported from Azure. The API returns no
  # validation_type/validation_token; required validation_type below only
  # satisfies the schema and ignore_changes prevents a forced replacement.
  validation_type = "cname-delegation"
  lifecycle {
    ignore_changes = [validation_type]
  }
}

resource "azurerm_static_web_app_custom_domain" "ffilt_us" {
  static_web_app_id = azurerm_static_web_app.sutliff_dashboard.id
  domain_name       = "ffilt.us"
  # Already-Ready domain imported from Azure. The API returns no
  # validation_type/validation_token; required validation_type below only
  # satisfies the schema and ignore_changes prevents a forced replacement.
  validation_type = "cname-delegation"
  lifecycle {
    ignore_changes = [validation_type]
  }
}
