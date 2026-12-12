# Firstful adoption: import all 6 existing resources into remote state.
# CI plan against empty state showed "6 to add" (real re-create attempts);
# without these blocks the PR could not adopt safely. Once the first
# plan shows all-imported/no-op, these blocks become no-ops (keep them:
# future fresh states re-adopt by ID, and they pin resource identity).
import {
  to = azurerm_resource_group.are_we_fcked
  id = "/subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/are-we-fcked_group"
}

import {
  to = azurerm_resource_group.sutliff_dashboard
  id = "/subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/rg-sutliff-dashboard"
}

import {
  to = azurerm_static_web_app.are_we_fcked
  id = "/subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/are-we-fcked_group/providers/Microsoft.Web/staticSites/are-we-fcked"
}

import {
  to = azurerm_static_web_app.sutliff_dashboard
  id = "/subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/rg-sutliff-dashboard/providers/Microsoft.Web/staticSites/sutliff-dashboard"
}

import {
  to = azurerm_static_web_app_custom_domain.arewefucked_xyz
  id = "/subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/are-we-fcked_group/providers/Microsoft.Web/staticSites/are-we-fcked/customDomains/arewefucked.xyz"
}

import {
  to = azurerm_static_web_app_custom_domain.ffilt_us
  id = "/subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/rg-sutliff-dashboard/providers/Microsoft.Web/staticSites/sutliff-dashboard/customDomains/ffilt.us"
}
