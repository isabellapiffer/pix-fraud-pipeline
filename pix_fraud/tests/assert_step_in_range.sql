SELECT step
FROM {{ ref('silver_transactions') }}
WHERE step < 1 OR step > 744
