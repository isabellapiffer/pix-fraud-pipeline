import duckdb
from sklearn.metrics import precision_score, recall_score
from sklearn.tree import DecisionTreeClassifier, export_text

connection = duckdb.connect('pix_fraud/dev.duckdb', read_only=True)

df = connection.sql("""
    SELECT step, type, amount, isFraud, isFlaggedFraud
    FROM silver_transactions
    WHERE type IN ('TRANSFER', 'CASH_OUT')
""").df()

df['hour'] = df['step'] % 24
df['is_transfer'] = (df['type'] == 'TRANSFER').astype(int)

df['day'] = (df['step'] - 1) // 24 + 1

train = df[df['day'] <= 20]
test = df[df['day'] > 20]

features = ['is_transfer', 'amount', 'hour']

# choose max_depth using only training days: fit on days 1-15, validate on days 16-20
fit_days = train[train['day'] <= 15]
validation = train[train['day'] > 15]

for depth in (3, 5):
    candidate = DecisionTreeClassifier(max_depth=depth, random_state=42)
    candidate.fit(fit_days[features], fit_days['isFraud'])
    flagged = candidate.predict(validation[features]) == 1
    print('max_depth', depth,
          'recall:', round(recall_score(validation['isFraud'], flagged) * 100, 1),
          'precision:', round(precision_score(validation['isFraud'], flagged) * 100, 1))

model = DecisionTreeClassifier(max_depth=5, random_state=42)
model.fit(train[features], train['isFraud'])

print(export_text(model, feature_names=features))

results = {
    'tree': model.predict(test[features]) == 1,
    'my rules': (test['amount'] > 1000000) & (test['hour'].between(2, 7)),
    'original rule': test['isFlaggedFraud'] == 1,
}
fraud = test['isFraud'] == 1

for name, flagged in results.items():
    print(name)
    print('  frauds caught:', (flagged & fraud).sum())
    print('  false alarms:', (flagged & ~fraud).sum())
    print('  recall:', round(recall_score(fraud, flagged) * 100, 1))
    print('  precision:', round(precision_score(fraud, flagged) * 100, 1))
