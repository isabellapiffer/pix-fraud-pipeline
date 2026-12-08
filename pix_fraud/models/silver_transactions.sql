SELECT step, type, amount, nameOrig, nameDest, isFraud, isFlaggedFraud
FROM {{ ref('bronze_transactions') }}
WHERE amount != 0