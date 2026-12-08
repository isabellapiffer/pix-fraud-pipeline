SELECT *, 
CASE
  WHEN type in ('TRANSFER', 'CASH_OUT') AND step % 24 BETWEEN 3 AND 6 AND amount > 1000000 THEN 'alto'
  WHEN type in ('TRANSFER', 'CASH_OUT') AND step % 24 BETWEEN 2 AND 7 AND amount > 1000000 THEN 'medio'
  ELSE 'baixo'
END AS risk_level
FROM {{ ref('silver_transactions') }}
