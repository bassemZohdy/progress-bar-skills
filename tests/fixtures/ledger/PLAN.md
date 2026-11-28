# Delivery plan

One block per work package. The `status:` field of a block is the truth about it; a checklist
inside a block is the working notes of whoever has it, not a list of work packages.

## Milestone 1: Read feeds

### WP-01 Fetch a feed

status: done
owner: ana

### WP-02 Parse RSS and Atom

status: done
owner: ana

- [x] RSS 2.0
- [x] Atom 1.0
- [ ] JSON Feed, if somebody asks

### WP-03 Store entries

status: in progress
owner: ben

- [x] schema
- [ ] drop entries seen before

## Milestone 2: Stay current

### WP-04 Refresh on a schedule

status: blocked
blocked by: the decision between a daemon and a timer of the system

### WP-05 Mark entries read

status: todo

### WP-06 OPML import

status: cancelled
reason: nobody asked for it

### WP-07 Keyboard navigation

status: done
owner: ben

## Milestone 3: Share

### WP-08 Export starred entries

status: planned
