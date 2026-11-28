## Barramento de eventos (tecnico/arquitetura.md §4). Por enquanto só o que o
## filtro precisa; os demais sinais entram com os sistemas do M3.
extends Node

## O dono de uma luz habitada passou a ser conhecido: a luz entra no reflexo.
signal light_owner_known(id: String)
