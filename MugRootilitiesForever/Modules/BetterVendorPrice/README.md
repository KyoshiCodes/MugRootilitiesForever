# BetterVendorPrice in MRF

BetterVendorPrice v2.1.4 by MooreaTV. The original source is available from [the BetterVendorPrice project](https://github.com/mooreatv/BetterVendorPrice). These sources retain the upstream LGPL v3 terms. The accompanying COPYING and COPYING.LESSER files contain the license texts.

MRF wraps the source with its module loader, uses an MRF account settings namespace, and registers the original commands only when the standalone addon is absent. The bridge snapshots supported settings and kept item IDs while the standalone is running. MRF adds a combat guard to restacking, preserves the user's imported preference and defaults new installs to manual restacking. The tooltip bridge uses the enabled AuctionDB tooltip preference to avoid a repeated unit price. Source files are bundled in readable form so the integration can be inspected or modified.
