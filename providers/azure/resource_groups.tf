# Imported existing resource groups (do not recreate).
resource "azurerm_resource_group" "are_we_fcked" {
  name     = "are-we-fcked_group"
  location = "centralus"
}

resource "azurerm_resource_group" "sutliff_dashboard" {
  name     = "rg-sutliff-dashboard"
  location = "eastus2"
}
