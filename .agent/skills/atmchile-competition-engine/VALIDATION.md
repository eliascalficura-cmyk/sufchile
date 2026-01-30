# ✅ ATMCHILE Competition Engine - Checklist de Validación

Este documento te guía paso a paso para validar que tu implementación cumple con todos los requisitos de la arquitectura profesional.

## 📋 PRE-DEPLOYMENT CHECKLIST

### 🔧 Configuración Inicial

- [ ] **Firebase Project Created**
  ```bash
  firebase projects:list
  # Debe mostrar tu proyecto ATMCHILE
  ```

- [ ] **Google Cloud SDK Installed**
  ```bash
  gcloud --version
  # Debe mostrar versión >= 400.0.0
  ```

- [ ] **Node.js >= 18**
  ```bash
  node --version
  # Debe mostrar v18.x.x o superior
  ```

- [ ] **Firebase CLI Installed**
  ```bash
  firebase --version
  # Debe mostrar versión >= 12.0.0
  ```

### 📁 Estructura de Proyecto

- [ ] **Directorio de Functions**
  ```bash
  test -d functions/src && echo "✅ OK" || echo "❌ MISSING"
  ```

- [ ] **Directorio de Cloud Run**
  ```bash
  test -d cloud-run/src && echo "✅ OK" || echo "❌ MISSING"
  ```

- [ ] **Firestore Rules**
  ```bash
  test -f firestore.rules && echo "✅ OK" || echo "❌ MISSING"
  ```

- [ ] **Firestore Indexes**
  ```bash
  test -f firestore.indexes.json && echo "✅ OK" || echo "❌ MISSING"
  ```

## 🧪 TESTING CHECKLIST

### Unit Tests

#### ✅ Test 1: Scoring Algorithm
```typescript
// __tests__/scoring.test.ts
import { calculateAntigravityScore } from '../src/scoring/scoreCalculator';

describe('Antigravity Scoring', () => {
  it('should calculate correct score', () => {
    const result = calculateAntigravityScore({
      logisticsPoints: 100,
      efficiencyFactor: 0.8,
      totalTimeSeconds: 300,
      operationalCost: 50
    });
    
    // S = (100 × 0.8) / (300 + (50 × 0.1))
    //   = 80 / 305
    //   ≈ 0.262
    
    expect(result).toBeCloseTo(0.262, 3);
  });
  
  it('should reject invalid efficiency factor', () => {
    expect(() => {
      calculateAntigravityScore({
        logisticsPoints: 100,
        efficiencyFactor: 1.5, // ❌ > 1.0
        totalTimeSeconds: 300,
        operationalCost: 50
      });
    }).toThrow('Efficiency factor must be between 0.0 and 1.0');
  });
  
  it('should reject negative time', () => {
    expect(() => {
      calculateAntigravityScore({
        logisticsPoints: 100,
        efficiencyFactor: 0.8,
        totalTimeSeconds: -100, // ❌ negative
        operationalCost: 50
      });
    }).toThrow('Time must be positive');
  });
});
```

**Status:** [ ] PASS / [ ] FAIL

---

#### ✅ Test 2: Physics Validation
```typescript
// __tests__/validation.test.ts
import { validateGamePhysics } from '../src/validators/actionValidator';

describe('Anti-Cheat Validation', () => {
  it('should reject insufficient resources', () => {
    const action = {
      type: 'USE_RESOURCE',
      parameters: { amount: 150 },
      timestamp: admin.firestore.Timestamp.now()
    };
    
    const state = {
      resourcesAvailable: 100 // ❌ Less than required
    };
    
    const result = validateGamePhysics(action, state);
    
    expect(result.isValid).toBe(false);
    expect(result.reason).toBe('Insufficient resources');
    expect(result.penaltyCost).toBeGreaterThan(0);
  });
  
  it('should accept valid resource usage', () => {
    const action = {
      type: 'USE_RESOURCE',
      parameters: { amount: 50 },
      timestamp: admin.firestore.Timestamp.now()
    };
    
    const state = {
      resourcesAvailable: 100 // ✅ Sufficient
    };
    
    const result = validateGamePhysics(action, state);
    
    expect(result.isValid).toBe(true);
  });
  
  it('should reject future timestamps', () => {
    const futureTime = Date.now() + 10000; // 10 seconds in future
    
    const action = {
      type: 'USE_RESOURCE',
      parameters: { amount: 50 },
      timestamp: admin.firestore.Timestamp.fromMillis(futureTime)
    };
    
    const result = validateGamePhysics(action, { resourcesAvailable: 100 });
    
    expect(result.isValid).toBe(false);
    expect(result.reason).toContain('future');
  });
});
```

**Status:** [ ] PASS / [ ] FAIL

---

### Integration Tests

#### ✅ Test 3: Session Initialization
```typescript
// __tests__/integration/session.test.ts
import * as admin from 'firebase-admin';
import * as test from 'firebase-functions-test';
import { initializeSession } from '../src/index';

const testEnv = test();

describe('Session Management', () => {
  afterAll(() => testEnv.cleanup());
  
  it('should create new session for authenticated user', async () => {
    const wrapped = testEnv.wrap(initializeSession);
    
    const result = await wrapped({}, {
      auth: {
        uid: 'test-user-123',
        token: {}
      }
    });
    
    expect(result.sessionId).toBeDefined();
    
    // Verify in Firestore
    const sessionDoc = await admin.firestore()
      .doc(`competitions/${result.sessionId}`)
      .get();
    
    expect(sessionDoc.exists).toBe(true);
    expect(sessionDoc.data()?.competitorId).toBe('test-user-123');
    expect(sessionDoc.data()?.currentPhase).toBe('EXECUTION');
  });
  
  it('should reject unauthenticated request', async () => {
    const wrapped = testEnv.wrap(initializeSession);
    
    await expect(
      wrapped({}, { auth: null })
    ).rejects.toThrow('unauthenticated');
  });
});
```

**Status:** [ ] PASS / [ ] FAIL

---

#### ✅ Test 4: Action Validation Flow
```typescript
// __tests__/integration/action-flow.test.ts
describe('Action Validation Flow', () => {
  it('should validate action through complete flow', async () => {
    // 1. Create session
    const sessionId = 'test-session-123';
    await admin.firestore().doc(`competitions/${sessionId}`).set({
      sessionId,
      competitorId: 'test-user',
      currentPhase: 'EXECUTION',
      state: {
        resourcesAvailable: 100,
        resourcesUsed: 0,
        logisticsPoints: 0,
        operationalCost: 0,
        elapsedTime: 0
      }
    });
    
    // 2. Create action (triggers Cloud Function)
    const actionRef = admin.firestore()
      .doc(`competitions/${sessionId}/actions/action-1`);
    
    await actionRef.set({
      actionId: 'action-1',
      type: 'USE_RESOURCE',
      parameters: { amount: 10 },
      timestamp: admin.firestore.Timestamp.now(),
      validationStatus: 'PENDING'
    });
    
    // 3. Wait for Cloud Function to validate
    await new Promise(resolve => setTimeout(resolve, 1000));
    
    // 4. Check validation result
    const actionSnap = await actionRef.get();
    expect(actionSnap.data()?.validationStatus).toBe('VALID');
    
    // 5. Check state updated
    const sessionSnap = await admin.firestore()
      .doc(`competitions/${sessionId}`)
      .get();
    
    expect(sessionSnap.data()?.state.resourcesUsed).toBe(10);
    expect(sessionSnap.data()?.state.resourcesAvailable).toBe(90);
  });
});
```

**Status:** [ ] PASS / [ ] FAIL

---

### Performance Tests

#### ✅ Test 5: Validation Latency < 100ms
```typescript
// __tests__/performance/latency.test.ts
describe('Performance Requirements', () => {
  it('should validate action in < 100ms', async () => {
    const iterations = 100;
    const latencies: number[] = [];
    
    for (let i = 0; i < iterations; i++) {
      const start = Date.now();
      
      await validateGamePhysics({
        type: 'USE_RESOURCE',
        parameters: { amount: 10 },
        timestamp: admin.firestore.Timestamp.now()
      }, {
        resourcesAvailable: 100
      });
      
      const latency = Date.now() - start;
      latencies.push(latency);
    }
    
    const avgLatency = latencies.reduce((a, b) => a + b) / latencies.length;
    const p95Latency = latencies.sort()[Math.floor(iterations * 0.95)];
    
    console.log(`Average latency: ${avgLatency}ms`);
    console.log(`P95 latency: ${p95Latency}ms`);
    
    expect(avgLatency).toBeLessThan(100);
    expect(p95Latency).toBeLessThan(150);
  });
});
```

**Performance Target:**
- [ ] Average < 100ms
- [ ] P95 < 150ms

---

## 🔐 SECURITY CHECKLIST

### Firestore Rules Validation

- [ ] **Test: Unauthenticated users cannot read**
  ```bash
  firebase emulators:exec --only firestore \
    "npm run test:security -- --test-name 'denies read without auth'"
  ```

- [ ] **Test: Users cannot write to competitions directly**
  ```bash
  firebase emulators:exec --only firestore \
    "npm run test:security -- --test-name 'denies write to competitions'"
  ```

- [ ] **Test: Users can only create actions for themselves**
  ```bash
  firebase emulators:exec --only firestore \
    "npm run test:security -- --test-name 'allows action creation for own user'"
  ```

### Cloud Functions Security

- [ ] **All callable functions check authentication**
  ```typescript
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }
  ```

- [ ] **All inputs are validated**
  ```typescript
  if (!data.sessionId || typeof data.sessionId !== 'string') {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid sessionId');
  }
  ```

- [ ] **Rate limiting configured**
  ```yaml
  # firebase.json
  {
    "functions": {
      "enforceAppCheck": true,
      "runtime": "nodejs18"
    }
  }
  ```

## 🚀 DEPLOYMENT CHECKLIST

### Pre-Deployment

- [ ] **All tests passing**
  ```bash
  npm test
  ```

- [ ] **No linting errors**
  ```bash
  npm run lint
  ```

- [ ] **TypeScript compilation successful**
  ```bash
  npm run build
  ```

- [ ] **Environment variables configured**
  ```bash
  firebase functions:config:get
  ```

### Deploy Functions

- [ ] **Deploy to staging**
  ```bash
  firebase use staging
  firebase deploy --only functions
  ```

- [ ] **Smoke test on staging**
  ```bash
  curl -X POST https://us-central1-staging.cloudfunctions.net/initializeSession \
    -H "Authorization: Bearer $TOKEN"
  ```

- [ ] **Deploy to production**
  ```bash
  firebase use production
  firebase deploy --only functions
  ```

### Deploy Firestore Rules

- [ ] **Deploy rules**
  ```bash
  firebase deploy --only firestore:rules
  ```

- [ ] **Verify rules active**
  ```bash
  firebase firestore:rules:list
  ```

### Deploy Cloud Run

- [ ] **Build container**
  ```bash
  cd cloud-run
  npm run build
  docker build -t competition-api .
  ```

- [ ] **Deploy to Cloud Run**
  ```bash
  gcloud run deploy competition-api \
    --source . \
    --region us-central1 \
    --allow-unauthenticated
  ```

- [ ] **Verify endpoint**
  ```bash
  curl https://competition-api-xxx.run.app/health
  ```

## 📊 POST-DEPLOYMENT VALIDATION

### Monitoring Setup

- [ ] **Cloud Monitoring dashboard created**
  - Check: https://console.cloud.google.com/monitoring

- [ ] **Alert policies configured**
  - [ ] High error rate (> 5%)
  - [ ] High latency (> 500ms)
  - [ ] Low success rate (< 95%)

- [ ] **Logs flowing correctly**
  ```bash
  gcloud logging read "resource.type=cloud_function" --limit 10
  ```

### Functional Validation

- [ ] **Create test session**
  ```typescript
  const result = await initializeSession();
  console.log('Session created:', result.sessionId);
  ```

- [ ] **Perform test action**
  ```typescript
  await performAction(sessionId, 'USE_RESOURCE', { amount: 10 });
  ```

- [ ] **Verify real-time updates**
  ```typescript
  onSnapshot(doc(db, 'competitions', sessionId), (snap) => {
    console.log('State updated:', snap.data());
  });
  ```

- [ ] **Calculate test score**
  ```typescript
  const { score } = await calculateScore({ sessionId });
  console.log('Final score:', score);
  ```

- [ ] **Submit test feedback**
  ```typescript
  await captureFeedback({
    sessionId,
    type: 'BUG',
    severity: 'LOW',
    message: 'Test feedback'
  });
  ```

## 🎯 QUALITY GATES

### Code Quality

- [ ] **Test Coverage > 80%**
  ```bash
  npm run test:coverage
  # Statements: > 80%
  # Branches: > 75%
  # Functions: > 80%
  # Lines: > 80%
  ```

- [ ] **No TypeScript errors**
  ```bash
  tsc --noEmit
  ```

- [ ] **ESLint score > 9.0**
  ```bash
  npm run lint -- --format json > lint-report.json
  ```

### Performance Gates

- [ ] **Validation latency < 100ms (P95)**
- [ ] **Score calculation < 50ms (P95)**
- [ ] **Firestore reads < 1000 per session**
- [ ] **Firestore writes < 200 per session**

### Security Gates

- [ ] **No secrets in code**
  ```bash
  git secrets --scan
  ```

- [ ] **All dependencies up to date**
  ```bash
  npm audit
  # 0 vulnerabilities
  ```

- [ ] **Firestore rules tested**
  ```bash
  firebase emulators:exec --only firestore "npm run test:rules"
  ```

## ✅ FINAL SIGN-OFF

| Item | Status | Date | Reviewer |
|------|--------|------|----------|
| All unit tests passing | [ ] | ____ | _______ |
| All integration tests passing | [ ] | ____ | _______ |
| Performance gates met | [ ] | ____ | _______ |
| Security audit passed | [ ] | ____ | _______ |
| Monitoring configured | [ ] | ____ | _______ |
| Documentation complete | [ ] | ____ | _______ |
| Deployed to production | [ ] | ____ | _______ |

---

## 🐛 TROUBLESHOOTING COMMON FAILURES

### ❌ "Permission denied" in Firestore
**Solution:** Check Firestore rules. Ensure user is authenticated.
```bash
firebase emulators:start --only firestore
# Test rules in emulator UI
```

### ❌ Cloud Function timeout
**Solution:** Increase timeout or optimize query.
```typescript
export const myFunction = functions
  .runWith({ timeoutSeconds: 540 })
  .https.onCall(async (data) => { /* ... */ });
```

### ❌ "Insufficient permissions" in Cloud Run
**Solution:** Grant service account necessary roles.
```bash
gcloud projects add-iam-policy-binding PROJECT_ID \
  --member="serviceAccount:SERVICE_ACCOUNT" \
  --role="roles/datastore.user"
```

### ❌ High latency in validation
**Solution:** Add Firestore indexes.
```bash
firebase deploy --only firestore:indexes
```

---

**Una vez completado este checklist, tu motor de competencia ATMCHILE está listo para producción!** 🚀
