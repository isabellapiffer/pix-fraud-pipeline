SELECT amount
FROM {{ ref('silver_transactions') }}
WHERE amount = 0
