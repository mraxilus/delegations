# bouncer

The checker of identifiers. It checks each identifier against its type. Each type declares its
prefix beside its name, as `type User* {.typeid: "user".} = object`, and `TypeId[User]` is the
type of its identifiers. Each call takes the type itself, as `initTypeId(User)`, which makes a
new identifier. `TypeId[User]()` gives the nil identifier, `user_00000000000000000000000000`, and
each call of it gives that same identifier.

It reads and writes the TypeID of the TypeID specification 0.3.0. Inside each TypeID is a
universally unique identifier (UUID), as Request for Comments (RFC) 9562 defines it. It makes each
new UUIDv7 from the clock and the random source of the system. A project pins it through Atlas, or
imports `src/bouncer.nim` by a relative path where koch compiles both.

Authority replicated: the TypeID specification 0.3.0 of Jetify, with its files of cases, and RFC
9562 of the Internet Engineering Task Force (IETF), May 2024. The Architect asked for a shared
TypeID on #1454, and named the project there.

## Build and test

```sh
nim r koch test curator/bouncer  # this project alone: every suite, as one program
nim r koch check                 # every check a pull request runs
```

This needs the compiler that the project pins in `bouncer.nimble`.

## Published pages

None. Bouncer publishes no page.

## Status

The project holds the reader, the writer and the maker of TypeID and UUIDv7. Each misuse fails
the build with one error that says what to fix. It has a suite for each authority, and the suite
of its imports. Knower imports it by a relative path, for the TypeIDs of each row of a log of
claims.
Unreviewed by a human.
