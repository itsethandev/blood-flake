# Blood for Nix

This flake packages the [Blood compiler](https://github.com/anomalyco/blood) and standard library for `x86_64-linux`.

## Add Blood to NixOS

Add this input to your `flake.nix`:

```nix
inputs.blood.url = "github:itsethandev/blood-flake";
```

Include `blood` in your `outputs` arguments (`{ nixpkgs, blood, ... }:`).
Add this module to the `modules` list in `nixpkgs.lib.nixosSystem`:

```nix
{
  environment.systemPackages = [ blood.packages.x86_64-linux.default ];
}
```

Rebuild and switch to your new configuration, then run `blood --version` to verify the installation.
