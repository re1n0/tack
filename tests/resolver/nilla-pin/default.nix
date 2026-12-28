# SPDX-License-Identifier: EUPL-1.2

rec {
  inputs = {
    dep = {
      src = ./dep;
      loader = "raw";
      result = ./dep;
    };
    own = {
      src = ./own;
      loader = "raw";
      result = ./own;
    };
  };

  extend =
    {
      modules ? [ ],
      ...
    }:
    let
      lib = {
        modules = {
          override = priority: content: {
            __type__ = "override";
            inherit priority content;
          };
        };
      };

      merge =
        old: new:
        if new ? __type__ && new.__type__ == "override" then
          new.content
        else if builtins.isAttrs old && builtins.isAttrs new then
          builtins.foldl' (
            acc: k:
            acc
            // {
              ${k} = if acc ? ${k} then merge acc.${k} new.${k} else new.${k};
            }
          ) old (builtins.attrNames new)
        else
          new;

      config =
        let
          merged = builtins.foldl' (
            cfg: module:
            let
              m = if builtins.isFunction module then module { inherit lib; } else module;
            in
            merge cfg (m.config or { })
          ) { inputs = inputs; } modules;
        in
        # a raw loader passes src through, the same nilla's result does
        merged
        // {
          inputs = builtins.mapAttrs (_: input: input // { result = input.src; }) merged.inputs;
        };
    in
    {
      config = config;
      extend = extend;
    };
}
