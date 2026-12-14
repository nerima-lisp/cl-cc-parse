{
  description = "CL-CC parse features and parser adapters";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    cl-cc-ast = {
      url = "github:nerima-lisp/cl-cc-ast/a45c5acecfccb91a43f6a04251e8a5d6ec3d3213";
      flake = false;
    };
    cl-cc-bootstrap = {
      url = "github:nerima-lisp/cl-cc-bootstrap/027f6c9826010c15789454e69abd2930738b50af";
      flake = false;
    };
    cl-parser-kit = {
      url = "github:nerima-lisp/cl-parser-kit/6379014e6d85bdaecc57157611baa4ddf4b2b206";
      flake = false;
    };
    cl-weave = {
      url = "github:nerima-lisp/cl-weave/v1.4.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cl-nix-forge = {
      url = "github:nerima-lisp/cl-nix-forge/v0.8.0";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.orgsite.follows = "orgsite";
    };
    # Followed by cl-nix-forge for its docs support. This repository has no
    # documentation site, but keeping orgsite as a top-level input keeps the
    # lock file to one orgsite revision.
    orgsite = {
      url = "github:nerima-lisp/orgsite/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      cl-cc-ast,
      cl-cc-bootstrap,
      cl-parser-kit,
      cl-weave,
      cl-nix-forge,
      orgsite,
      treefmt-nix,
      ...
    }:
    let
      lib = nixpkgs.lib;
      systems = [ "x86_64-linux" ];
    in
    cl-nix-forge.lib.${builtins.head systems}.mkPackageFlake {
      inherit self nixpkgs systems;
      pname = "cl-cc-parse";
      asd = ./cl-cc-parse.asd;
      root = ./.;
      sourceInclude = [ ./t/export-surface.txt ];

      meta = {
        description = "CL-CC parse features and parser adapters";
        homepage = "https://github.com/nerima-lisp/cl-cc-parse";
        license = lib.licenses.mit;
        platforms = lib.platforms.unix;
      };

      # No `docs` attribute: this repository has no documentation site, so the
      # preset's default `docs = null` omits the docs package and its check
      # entirely. The glossary under docs/src is feature-lint input only.

      # Built derivations provide FASLs; raw input paths cannot accept writes.
      lispDependencies = ctx: [
        (ctx.cl.lispDerivation {
          lispSystem = "cl-cc-ast";
          version = ctx.cl.fromAsdSystem "${cl-cc-ast}/cl-cc-ast.asd";
          src = cl-cc-ast;
          lispDependencies = [ ];
        })
        (ctx.cl.lispDerivation {
          lispSystem = "cl-cc-bootstrap";
          version = ctx.cl.fromAsdSystem "${cl-cc-bootstrap}/cl-cc-bootstrap.asd";
          src = cl-cc-bootstrap;
          lispDependencies = [ ];
        })
        (ctx.cl.lispDerivation {
          lispSystem = "cl-parser-kit";
          version = ctx.cl.fromAsdSystem "${cl-parser-kit}/cl-parser-kit.asd";
          src = cl-parser-kit;
          lispDependencies = [ ];
        })
      ];
      lispCheckDependencies = ctx: [ cl-weave.packages.${ctx.system}.cl-weave ];
      timeoutSeconds = 120;
      killAfterSeconds = 15;
      treefmt.evalModule = treefmt-nix.lib.evalModule;

      extraOutputs = ctx: {
        checks.feature-lint = ctx.cl.mkFeatureLintCheck {
          src = ./.;
          featureDefinitions = "nix/feature-dependencies.sexp";
          glossary = "docs/src/reference/glossary.org";
          glossaryHeadingPrefix = "* ";
          exportSurface = "t/export-surface.txt";
          mode = "strict";
          legacyInternalRefs = "t/legacy-internal-refs.sexp";
          forbiddenNames = [
            "phases"
            "misc"
            "utils"
            "helpers"
          ];
          numberedPrefixes = [
            "FR-"
            "W"
          ];
          packagePrefix = "cl-cc/parse/";
          infraSuffix = "/infra";
        };
        checks.orphan-tests = ctx.cl.mkOrphanTestCheck {
          src = ./.;
          testRoots = [ "t" ];
          testSystems = [ "cl-cc-parse/test" ];
        };
      };
    };
}
