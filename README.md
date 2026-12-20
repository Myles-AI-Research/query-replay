# One prediction after a single pass

A learner sees examples of an unfamiliar pricing rule. After reading them once, it gets one new order. It may reopen several old orders of its choice. How much must it have kept to price the changes accurately?

For a Gaussian linear rule at high precision, reopening even a fixed fraction below the feature dimension still leaves a quadratic memory cost. One exact lookup can nevertheless save the cost of retaining very precise old labels. [Read the paper](paper.pdf) or inspect the [source](paper.typ).

## Result

There are n = ⌈αd⌉ independent standard Gaussian rows with exact labels from a uniform unit signal, for fixed α > 1. The question mixes a hidden row with independent Gaussian innovation of scale σ. Only one scalar must be correct within ε with probability at least 2/3. Each boundary of the initial pass has an M-bit state. After the pass the learner may adaptively retrieve k original records with unrestricted temporary space.

For fixed δ in (0,1), large d and sufficiently large σ/ε, the optimal number of retained bits has order

- **d² log₂(σ/ε)** for 1 ≤ k ≤ (1−δ)d.
- **d² log₂(σ/ε) + d log₂(1/ε)** for k = 0.

Constants may depend on α and δ. The archive is separate. Free exact key scans, offline preprocessing and contextualized external values change the model. Section 6 gives the exact zero-state optimum. Section 10 gives a regime where O(d log d) bits suffice. A matching positive-memory law when d−k is small remains open here.

The main external ingredient is [OpenAI's vector-recovery tail bound](https://github.com/openai/math/blob/main/preprints/Memory-and-precision-in-noiseless-Gaussian-regression-September-27-2026/build/sections/streaming.tex). We combine conditional simulation, an exceptional-direction bound for scalar answers and a partition by replayed sets. We make no assertion of priority over all unpublished or unindexed work.

## Evidence and checks

- [Proof map and assumptions](PROOFS.md) and [Lean output](lean.log). Selected lemmas were checked. The end-to-end result is a paper proof.
- [Design, budgets and limitations](EXPERIMENTS.md). Small tests include a reversal under better quantization, a learned readout, full solvers and named-field permutations. No language model speedup or general retrieval advantage is established.
- Quick start with Python 3.13 and the standard library. Run the following in this directory on an unmodified copy. Preserve file bytes, including line endings, for checksum validation.

```sh
python -B verify.py
```

For experiments use NumPy 2.3.2 and PyTorch 2.8.0 (CPU tested). The PDF check uses Typst's Python package 0.15.2, ReportLab 4.4.9 and pypdf 6.21.4. [requirements.txt](requirements.txt) lists direct dependencies. Use a compatible existing environment or install them in a new virtual environment. The tests and PDF rebuild may use different interpreters.

```sh
python -B verify.py --full
python -B verify.py --paper
```

The full check reruns synthetic scripts and training. It prints any changed numerical output for review and tests hit-rate tolerances for learned runs. Floating point and timings vary. The PDF check rebuilds in a temporary directory and checks the page count, key statements and absence of an author. To keep a rebuilt copy, run figure.py then compile paper.typ to a new PDF with Typst. No external checkpoints, datasets or GPU are required.

### Lean

Use Lean 4.33.1 with a built [mathlib tree at the tested commit](https://github.com/leanprover-community/mathlib4/tree/0df444a360eaa60ab8c11dca51a86af692955474). Run the following from that mathlib workspace, replacing the path with the location of this release.

```sh
python3 -B /path/to/query-replay/check_lean.py lake env lean
```

If lean is on PATH with the matching LEAN_PATH, run `python -B check_lean.py` here. Each file is fed to Lean from scratch via standard input. The script checks printed axiom lists. No upstream OpenAI library is needed for this partial verification.

## Attribution and terms

Suggested citation — *One Prediction After a Single Pass. Memory Limits with Adaptive Access to Raw Examples*, Query-Replay, version 1.0, 2026, [paper](paper.pdf). Include the original distribution link when available. OpenAI Codex assisted with mathematics, software and writing. This is a research note without external peer review.

- Original Python and Lean files and runnable command snippets are under the [MIT License](LICENSE). Preserve the notice and license in copies and substantial portions.
- Original manuscript, Typst source, figure, documentation and original presentation of synthetic results are under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit the title and version, link the source and license, preserve notices and identify modifications. Raw facts, hashes and diagnostics are supplied for verification without an exclusive claim.
- Third-party mathematics, quotes, linked resources, fonts and library components retain their own terms. No external library source, publication, dataset or third-party model weights are bundled. Included parameters come from synthetic training. The code license does not cover the paper.
