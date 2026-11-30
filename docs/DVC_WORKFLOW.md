# DVC_WORKFLOW.md — tracking large sweep archives

Git tracks code, `docs/`, `results/run_log.csv` and each `run_manifest.json`. Raw multi-run outputs in `results/sweeps/` are tracked by DVC: Git holds a small `.dvc` pointer (content hash), and the data lives in DVC storage.

## One-time setup (already done in this repo: `.dvc/` exists)
```bash
pip install dvc
```
```bash
dvc remote add -d storage <remote-url>   # e.g. s3://bucket/tas, gdrive://<id>, or /mnt/shared/dvc
```

## Archive a sweep
```bash
dvc add results/sweeps/<sweep_name>
```
```bash
git add results/sweeps/<sweep_name>.dvc && git commit -m "Sweep <sweep_name> (run_ids ...)"
```
```bash
dvc push
```

## Restore the data for a commit
```bash
git checkout <commit> && dvc pull results/sweeps/<sweep_name>.dvc
```

The sweep's `run_manifest.json` files record the code commit that produced the data; the `.dvc` pointer commit records which data goes with which code.
