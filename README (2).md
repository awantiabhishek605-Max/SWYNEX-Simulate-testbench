# Simulate testbench - gated_and_ctrl (simulated digital controller, Task 03)

All data is fictional/synthetic. No credentials or personal data. Tools: Icarus Verilog 12.0 (`iverilog`/`vvp`), Python 3.

## Deliverable
`tb/tb_gated_and_ctrl.v` - self-checking testbench. It works with any module named `gated_and_ctrl`
(ports `reset, enable, input_a, input_b, out`). The baseline DUT is the Task 02 output, `rtl/gated_and_ctrl.v`
(copied unchanged; practice-data.csv is identical to Task 02's).

## What the testbench checks
- **A) CSV-driven:** applies each row of the supplied file, compares the DUT output to `expected_output`, writes `observed_*.csv` (expected, observed, PASS/FAIL per row).
- **B) Exhaustive:** all 16 input combinations against a reference model written inside the testbench, independent of the CSV.
- **C) Data sanity:** flags any CSV `expected_output` that disagrees with the reference model, so a wrong data row is not blamed on the DUT.
- Final line is `RESULT: PASS` or `RESULT: FAIL`.
- Missing CSV fields are applied as `x`, never silently replaced. The marker `NOTOUT1` means the output must not be a definite 1.

## Workflow (original -> output)
`data/practice-data.csv` -> `scripts/csv2vec.py` -> `results/practice.vec` -> testbench + DUT -> `results/log_practice.txt`, `results/observed_practice.csv`, `results/wave.vcd`.
Reproduce everything: `./scripts/run.sh`.

## Files
| Path | Role |
|---|---|
| `data/practice-data.csv`, `data-dictionary.csv` | Supplied inputs (unmodified) |
| `data/synthetic-cases.csv` | **Synthetic**: missing-input and reset-priority cases |
| `data/synthetic-bad-expected.csv` | **Synthetic**, intentionally wrong expected values |
| `tb/mutants/*.v` | 5 deliberately faulty DUT variants (synthetic) |
| `results/` | Logs, observed CSVs, `wave.vcd`, `validation.csv` |

## Validation (`results/validation.csv`)
| ID | Case | Expected | Observed |
|---|---|---|---|
| T01 | Normal: 16 practice rows | all match | 16/16 PASS |
| T02 | Missing input (S01, S03) | not a definite 1 | x, x: PASS |
| T03 | Reset with all else 1 (T16, S02) | 0 | 0, 0: PASS |
| T04 | Wrong expected values (B01, B02) | testbench reports FAIL | FAIL x2, data flagged: PASS |
| T05 | 5 faulty DUTs | all reported FAIL | 5/5 caught: PASS |

## Assumptions and decisions
- Reset is active-high and dominant; the DUT is combinational (no clock in the data), so the testbench applies inputs, waits 5 ns, then samples.
- The reference model is derived from the same truth table as the DUT, so it checks consistency with the supplied data, not against an independent spec.

## Limitations
- Only 16 input combinations exist, so the exhaustive check gives full functional coverage of this module. It does not cover timing, glitches or clocked behaviour.
- `x` results for missing inputs are simulation-only; hardware has no `x`.
- Mutation testing uses 5 hand-written faults, not an exhaustive fault list.
- No gate-level simulation was run for this task.
