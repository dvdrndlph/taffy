set work_mem = '128GB';
SELECT a.aid, a.abalance, t.tbalance, b.bbalance
FROM pgbench_accounts a
JOIN pgbench_tellers t ON a.bid = t.bid
JOIN pgbench_branches b ON a.bid = b.bid
order by a.aid;

