# tailor

The module that lets every way of input reach every action of a program, alone or with another. A
program lists its actions, and this project holds the rest.

## Standards

The root glossary holds the default standards, and this project has selected none of its own.

## Language

**Action**:
What a program can do for a person, such as to move a thing or to set a size. Every modality can
give each one.
_Avoid_: act, command, operation, task

**Medium**:
The broad channel that an input goes through: acoustic, tactile or visual. A visual input is a
movement of the person that a sensor sees, such as a turn of the eyes.
_Avoid_: channel

**Modality**:
One way to give input within a medium, such as keys, touch, voice or eyes. EMMA calls it a mode, and
it is never a state of the program, as the insert mode of an editor is.
_Avoid_: mode, device

**Input focus**:
The one location where the next input will occur, with the thing that stands there. All modalities
share it.
_Avoid_: hand, cursor, pointer

**Activation**:
The signal by which a person lets an action run, such as Enter or a spoken yes. A move of the input
focus is never one.
_Avoid_: go, trigger, confirmation, invocation

**Topic**:
A word under which a person finds actions, such as style or text. A topic can hold a narrower one,
and one action can stand in several.
_Avoid_: group, folder, step, category
