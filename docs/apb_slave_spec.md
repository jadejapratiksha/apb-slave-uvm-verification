# APB Slave Specification

## Overview

This project implements an AMBA APB3 compliant slave peripheral with a simple memory-mapped register block.

The slave supports:

* 32-bit address bus
* 32-bit data bus
* Read transactions
* Write transactions
* Ready response generation
* Error response generation for invalid addresses

## Register Map

| Address | Register   | Access | Reset Value |
| ------- | ---------- | ------ | ----------- |
| 0x00    | CTRL_REG   | RW     | 0x00000000  |
| 0x04    | STATUS_REG | RO     | 0x00000001  |
| 0x08    | DATA_REG0  | RW     | 0x00000000  |
| 0x0C    | DATA_REG1  | RW     | 0x00000000  |

## APB Inputs

* PCLK
* PRESETn
* PSEL
* PENABLE
* PWRITE
* PADDR[31:0]
* PWDATA[31:0]

## APB Outputs

* PRDATA[31:0]
* PREADY
* PSLVERR

## Functional Requirements

### Write Transaction

When:

* PSEL = 1
* PENABLE = 1
* PWRITE = 1

The slave shall store PWDATA into the addressed register.

### Read Transaction

When:

* PSEL = 1
* PENABLE = 1
* PWRITE = 0

The slave shall drive PRDATA with the addressed register contents.

### Invalid Address

If an unsupported address is accessed:

* PSLVERR shall assert
* Write shall be ignored
* Read shall return 0xDEADBEEF

### Reset Behavior

When PRESETn = 0:

CTRL_REG   = 0x00000000

STATUS_REG = 0x00000001

DATA_REG0  = 0x00000000

DATA_REG1  = 0x00000000

## Verification Goals

* Verify all registers
* Verify reset values
* Verify valid reads
* Verify valid writes
* Verify invalid address handling
* Verify protocol timing
* Achieve >95% functional coverage
* Achieve 100% assertion pass rate

