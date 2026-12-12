# File read budget · 13 December 2026

Run `python3 tests/read_cost.py`. Median of 31 repeated local reads per mode. The benchmark uses the Notes fixture with either one or 500 copies of the same implementation. It models a full scan, a valid status snapshot and a refresh that also reads the prior snapshot. All cases assume the same three capabilities and the same scores.

```text
implementation copies | path | files | bytes | median microseconds
1 | cold | 3 | 248 | 13.2
1 | warm | 2 | 401 | 9.2
1 | refresh | 4 | 570 | 17.4
500 | cold | 502 | 51645 | 2568.4
500 | warm | 2 | 401 | 8.9
500 | refresh | 503 | 51967 | 2651.7
```

The large warm path reads two documents and zero source files. On a small project the snapshot can cost more bytes than a direct scan. Try a named snapshot for predictable single-file lookup. These are prescribed file reads on a local filesystem, excluding file discovery, model inference and network latency. They do not measure a host's actual tool selection or input tokens. Token telemetry was unavailable.
