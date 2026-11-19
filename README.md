# FPGA Four-Digit Slot Machine

CPE 2301 Final Project using SystemVerilog and the Basys 3 FPGA board.

**TEAM**: Vincent Le, Malik Abdukarimov, Michael McGuinness


## Overview

Four seven-segment digits represent slot-machine reels. Players set starting digits and press the center button to begin. Reels advance and stop sequentially from left to right. A matching combination of digits result in a win.

## Setup
- **Board:** Basys 3
- **FPGA:** xc7a35t-cpg236-1L

1. Clone this repositroy
2. Open 'four-digit-slot-machine' in Vivado
3. Confirm all design, simulation, and constraint files are present.
4. Run behavioral sim


VS Code can be used to edit source files. The SystemVerilog extension doesn't install a simulator or FPGA build tools

## Controls 
| Control | Behavior | When accepted |
|---|---|---|
| S0 | 0 = reset; 1 = enable | Always |
| S1–S4 | Increment the corresponding starting digit | Idle only |
| S5 | Display credit balance | No spin in progress |
| Center button | Start spin | Enabled and idle |

**Switch activation:** TBD — define whether only off-to-on transitions count.

## Game Rules

- Digits range from 0–9 and wrap from 9 to 0.
- Reels move sequentially from left to right.
- Each reel advances 28–38 steps.
- Step-selection method: TBD.
- Reel step interval: TBD.
- Each stopped reel blinks before the next begins.
- Blink duration/count: TBD.
- Jackpot condition: 7777.
- Jackpot LEDs blink until reset.
- Starting another round after a loss: TBD.
- Starting another round after a win: TBD.
- Reset behavior for all stored values: TBD.

## Credits

| Rule | Behavior |
|---|---|
| Initial balance | TBD |
| Win | Double balance |
| Loss | Subtract 1 |
| Zero balance | TBD |
| Maximum balance | TBD |
| Reset | TBD |

## Repository Layout

| Location | Contents |
|---|---|
| `four-digit-slot-machine.xpr` | Vivado project |
| `four-digit-slot-machine.srcs/sources_1/new/` | Design modules |
| `four-digit-slot-machine.srcs/sim_1/new/` | Testbenches |
| `four-digit-slot-machine.srcs/constrs_1/` | Board constraints |
| `.gitignore` | Generated-file exclusions |
| `README.md` | Setup and team agreements |

## Responsibilities

| Member | Ownership |
|---|---|
| Vincent | FSM, input handling, top-level integration |
| Malik | Reel counters, pseudo-random generation, reel timing |
| Michael | Display decoding/multiplexing, credits, LEDs |
| Everyone | Simulation, integration, board testing, report |

## Module Interfaces

Finalize this table before implementing modules independently.
Add one row for every signal crossing a module boundary.

| Signal | Width | Producer | Consumer | Meaning / timing |
|---|---|---|---|---|
| `clk` | 1 | Top | All modules | Shared board clock |
| `rst` | 1 | Input handling | All modules | Reset behavior: TBD |
| `start_reel` | 1 | Controller | Reel engine | One-clock pulse |
| `reel_index` | 2 | Controller | Reel engine | 0 = leftmost; 3 = rightmost |
| `reel_done` | 1 | Reel engine | Controller | One-clock completion pulse |
| `reel_digits` | 16 | Reel engine | Controller/display | Four 4-bit decimal digits |

### Shared Conventions

- Use the rising edge of the shared clock.
- Use clock enables for slower actions.
- Reset polarity and timing: TBD.
- Digit ordering: TBD.
- Each stored value has one owning module.
- Document whether each control is a pulse or a held level.

## Git Workflow

1. Pull the latest `main`.
2. Create a branch for your task.
3. Edit your assigned files.
4. Run the relevant simulation.
5. Commit and push your branch.
6. Open a pull request describing changes and verification.

**Vivado project-file owner:** TBD.

Coordinate `.xpr` changes with that person. New `.sv` files must be
added to the appropriate Vivado design or simulation source set.

Do not commit generated build folders, logs, or waveform databases.

## Testing

### Run Simulation

1. Open the project in Vivado.
2. Select the required testbench as the simulation top.
3. Run behavioral simulation.
4. Check expected outputs and testbench results.

### Program the Board

1. Run synthesis.
2. Run implementation and review timing/constraint results.
3. Generate the bitstream.
4. Connect the Basys 3.
5. Open Hardware Manager and program the device.

### Verification Checklist

- [ ] Reset initializes all modules.
- [ ] Reset interrupts an active spin.
- [ ] Each control activation produces one action.
- [ ] Manual digit changes work only while idle.
- [ ] Digits wrap from 9 to 0.
- [ ] Reels run in the correct order.
- [ ] Step counts stay within the agreed range.
- [ ] Stopped digits blink correctly.
- [ ] Display scanning continues during spinning/blinking.
- [ ] 7777 triggers the jackpot.
- [ ] Other results trigger a loss.
- [ ] Credits update once per game.
- [ ] Zero and maximum credit limits work.
- [ ] A fresh clone opens without missing files.

## Current Status

- [x] Proposal drafted
- [x] GitHub repository created
- [ ] Behavior and interfaces finalized
- [ ] Individual modules implemented and simulated
- [ ] Full design integrated
- [ ] FPGA testing completed
- [ ] Report and presentation completed

## Known Issues / Open Decisions

- TBD