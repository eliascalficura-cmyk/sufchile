# ATMCHILE Competition Engine - Resources

## 📚 Documentación Técnica

### Google Cloud Platform
- [Firestore Documentation](https://firebase.google.com/docs/firestore)
- [Cloud Functions Best Practices](https://firebase.google.com/docs/functions/best-practices)
- [Cloud Run Documentation](https://cloud.google.com/run/docs)
- [Firebase Security Rules](https://firebase.google.com/docs/rules)

### TypeScript & Node.js
- [TypeScript Handbook](https://www.typescriptlang.org/docs/)
- [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices)
- [Express.js Guide](https://expressjs.com/en/guide/routing.html)

## 🔧 Herramientas de Desarrollo

### Firebase CLI Commands
```bash
# Emulator local
firebase emulators:start

# Deploy functions
firebase deploy --only functions

# Deploy firestore rules
firebase deploy --only firestore:rules

# Ver logs en tiempo real
firebase functions:log --only functionName
```

### Cloud Run Commands
```bash
# Build y deploy
gcloud run deploy competition-api \
  --source . \
  --region us-central1 \
  --allow-unauthenticated

# Ver logs
gcloud run logs read competition-api --region us-central1

# Configurar variables de entorno
gcloud run services update competition-api \
  --set-env-vars="NODE_ENV=production"
```

### Firestore Utilities
```bash
# Export data
gcloud firestore export gs://your-bucket/backups

# Import data
gcloud firestore import gs://your-bucket/backups

# Create index
firebase firestore:indexes
```

## 🧪 Testing

### Unit Tests (Jest)
```json
{
  "devDependencies": {
    "@types/jest": "^29.0.0",
    "jest": "^29.0.0",
    "ts-jest": "^29.0.0"
  },
  "scripts": {
    "test": "jest",
    "test:watch": "jest --watch",
    "test:coverage": "jest --coverage"
  }
}
```

### Integration Tests
```typescript
import * as admin from 'firebase-admin';
import * as test from 'firebase-functions-test';

const testEnv = test();

describe('validatePlayerAction', () => {
  it('should reject invalid resource usage', async () => {
    const action = {
      type: 'USE_RESOURCE',
      parameters: { amount: 1000 },
      timestamp: admin.firestore.Timestamp.now()
    };
    
    const state = {
      resourcesAvailable: 100
    };
    
    const result = validateGamePhysics(action, state);
    expect(result.isValid).toBe(false);
    expect(result.reason).toBe('Insufficient resources');
  });
});
```

## 📊 Monitoreo y Alertas

### Cloud Monitoring Dashboard
```typescript
// Crear dashboard programáticamente
import { DashboardsServiceClient } from '@google-cloud/monitoring-dashboards';

const client = new DashboardsServiceClient();

const dashboard = {
  displayName: 'ATMCHILE Competition Metrics',
  widgets: [
    {
      title: 'Active Sessions',
      xyChart: {
        dataSets: [{
          timeSeriesQuery: {
            timeSeriesFilter: {
              filter: 'metric.type="custom.googleapis.com/atmchile/competition/active_sessions"'
            }
          }
        }]
      }
    },
    {
      title: 'Average Score',
      xyChart: {
        dataSets: [{
          timeSeriesQuery: {
            timeSeriesFilter: {
              filter: 'metric.type="custom.googleapis.com/atmchile/competition/score"',
              aggregation: {
                alignmentPeriod: { seconds: 60 },
                perSeriesAligner: 'ALIGN_MEAN'
              }
            }
          }
        }]
      }
    }
  ]
};
```

### Alerting Policies
```typescript
import { AlertPolicyServiceClient } from '@google-cloud/monitoring';

const alertClient = new AlertPolicyServiceClient();

const alertPolicy = {
  displayName: 'High Error Rate',
  conditions: [{
    displayName: 'Error rate > 5%',
    conditionThreshold: {
      filter: 'metric.type="cloudfunctions.googleapis.com/function/execution_count" AND metric.label.status="error"',
      comparison: 'COMPARISON_GT',
      thresholdValue: 0.05,
      duration: { seconds: 300 }
    }
  }],
  notificationChannels: ['projects/PROJECT_ID/notificationChannels/CHANNEL_ID']
};
```

## 🔐 Security Best Practices

### Environment Variables
```bash
# Never commit these to Git!
# Use Secret Manager instead

# .env.local
FIREBASE_API_KEY=xxxxx
FIREBASE_PROJECT_ID=atmchile-prod
GOOGLE_CLOUD_PROJECT=atmchile-prod
NODE_ENV=development
```

### Using Secret Manager
```bash
# Create secret
echo -n "my-secret-value" | gcloud secrets create api-key --data-file=-

# Grant access to Cloud Run
gcloud secrets add-iam-policy-binding api-key \
  --member="serviceAccount:SERVICE_ACCOUNT_EMAIL" \
  --role="roles/secretmanager.secretAccessor"

# Use in Cloud Run
gcloud run deploy competition-api \
  --set-secrets="API_KEY=api-key:latest"
```

## 🚀 Performance Optimization

### Firestore Query Optimization
```typescript
// ❌ Bad: Reads all documents
const allSessions = await db.collection('competitions').get();
const activeSessions = allSessions.docs.filter(d => d.data().currentPhase === 'EXECUTION');

// ✅ Good: Server-side filtering
const activeSessions = await db
  .collection('competitions')
  .where('currentPhase', '==', 'EXECUTION')
  .limit(10)
  .get();
```

### Caching Strategy
```typescript
import { createClient } from 'redis';

const redis = createClient({ url: process.env.REDIS_URL });

async function getLeaderboard() {
  const cached = await redis.get('leaderboard');
  
  if (cached) {
    return JSON.parse(cached);
  }
  
  const leaderboard = await computeLeaderboard();
  
  await redis.setEx('leaderboard', 60, JSON.stringify(leaderboard));
  
  return leaderboard;
}
```

## 📈 Analytics & Metrics

### Custom Metrics to Track
- **Competition Metrics**
  - Total sessions started
  - Average session duration
  - Completion rate
  - Average score
  - Score distribution

- **Performance Metrics**
  - Validation latency (target: <100ms)
  - Score calculation time
  - Database read/write operations
  - API response time

- **Business Metrics**
  - Daily active competitors
  - Retention rate
  - Cheat detection rate
  - Bug report rate

### BigQuery Integration
```typescript
import { BigQuery } from '@google-cloud/bigquery';

const bigquery = new BigQuery();

export async function exportSessionToBigQuery(session: Session) {
  const dataset = bigquery.dataset('atmchile_analytics');
  const table = dataset.table('sessions');
  
  const row = {
    session_id: session.sessionId,
    competitor_id: session.competitorId,
    start_time: session.startTime.toDate(),
    end_time: session.endTime?.toDate(),
    final_score: session.finalScore,
    logistics_points: session.state.logisticsPoints,
    efficiency: session.state.resourcesAvailable / 100,
    duration: session.state.elapsedTime,
    cost: session.state.operationalCost
  };
  
  await table.insert([row]);
}
```

## 🐛 Debugging Tips

### Enable Debug Logging
```typescript
// functions/src/index.ts
import * as functions from 'firebase-functions';

functions.logger.setLogLevel('DEBUG');

export const myFunction = functions.https.onCall((data, context) => {
  functions.logger.debug('Function called', { data, context });
  // ...
});
```

### Local Debugging
```bash
# Start emulators with debug
firebase emulators:start --inspect-functions

# Attach debugger (VS Code launch.json)
{
  "type": "node",
  "request": "attach",
  "name": "Attach to Functions",
  "port": 9229,
  "restart": true
}
```

## 📦 Deployment Checklist

- [ ] All tests passing
- [ ] Environment variables configured
- [ ] Firestore indexes deployed
- [ ] Security rules tested
- [ ] Monitoring dashboards created
- [ ] Alerting policies set up
- [ ] Documentation updated
- [ ] Backup strategy in place
- [ ] Load testing completed
- [ ] Security audit passed

## 🆘 Troubleshooting

### Common Issues

**Problem:** "Missing or insufficient permissions"
```typescript
// Solution: Check Firestore rules
// Make sure user is authenticated
const user = auth.currentUser;
if (!user) {
  throw new Error('Must be logged in');
}
```

**Problem:** Cloud Function timeout
```typescript
// Solution: Increase timeout
export const longRunningTask = functions
  .runWith({ timeoutSeconds: 540 }) // 9 minutes max
  .https.onCall(async (data, context) => {
    // ...
  });
```

**Problem:** Firestore quota exceeded
```bash
# Solution: Implement batching
const batch = db.batch();
updates.forEach(update => {
  const ref = db.doc(`competitions/${update.id}`);
  batch.update(ref, update.data);
});
await batch.commit();
```

## 📞 Support

- **Discord:** [ATMCHILE Dev Community](#)
- **Email:** dev@atmchile.com
- **GitHub Issues:** [atmchile/competition-engine](#)
