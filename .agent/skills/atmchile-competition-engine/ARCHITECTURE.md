# 🏗️ ATMCHILE Competition Engine - Diagrama de Arquitectura

## 📐 Vista General del Sistema

```
┌─────────────────────────────────────────────────────────────────┐
│                         CLIENTE (Web/Mobile)                     │
│  ┌──────────────┐  ┌──────────────┐  ┌─────────────────────┐   │
│  │  Auth UI     │  │  Game UI     │  │  Dashboard UI       │   │
│  └──────┬───────┘  └──────┬───────┘  └──────────┬──────────┘   │
└─────────┼──────────────────┼───────────────────────┼─────────────┘
          │                  │                       │
          │ Firebase Auth    │ Firestore SDK         │ API Calls
          │                  │                       │
┌─────────▼──────────────────▼───────────────────────▼─────────────┐
│                      FIREBASE / GOOGLE CLOUD                      │
│                                                                   │
│  ┌─────────────────┐  ┌──────────────────────────────────────┐  │
│  │ Firebase Auth   │  │          Firestore Database           │  │
│  │  - Login        │  │   ┌───────────────────────────────┐   │  │
│  │  - Register     │  │   │  /competitors/{uid}           │   │  │
│  │  - Token Mgmt   │  │   │  /competitions/{sessionId}    │   │  │
│  └─────────────────┘  │   │    - /actions/{actionId}      │   │  │
│                       │   │    - /snapshots/{snapshotId}  │   │  │
│  ┌─────────────────┐  │   │  /feedback/{feedbackId}       │   │  │
│  │ Cloud Functions │  │   └───────────────────────────────┘   │  │
│  │                 │  └──────────────────────────────────────┘  │
│  │ ┌─────────────┐ │                    ▲                       │
│  │ │ Triggers:   │ │                    │                       │
│  │ │             │ │                    │ Real-time Updates     │
│  │ │ onCreate    │─┼────────────────────┘                       │
│  │ │ Action      │ │                                            │
│  │ │             │ │  ┌──────────────────────────────────────┐  │
│  │ │ ✓ Validate  │ │  │         Cloud Run (Stateless)        │  │
│  │ │ ✓ Update    │ │  │                                      │  │
│  │ │   State     │ │  │  POST /api/calculate-score          │  │
│  │ │ ✓ Check     │ │  │  GET  /api/leaderboard             │  │
│  │ │   Physics   │ │  │  POST /api/generate-report         │  │
│  │ └─────────────┘ │  │                                      │  │
│  │                 │  └──────────────────────────────────────┘  │
│  │ ┌─────────────┐ │                                            │
│  │ │ Callable:   │ │  ┌──────────────────────────────────────┐  │
│  │ │             │ │  │      Cloud Monitoring                │  │
│  │ │ initSession │ │  │                                      │  │
│  │ │ genReport   │ │  │  - Latency Metrics                  │  │
│  │ │ captureFB   │ │  │  - Error Rates                      │  │
│  │ └─────────────┘ │  │  - Custom Metrics (Scores)          │  │
│  └─────────────────┘  │  - Alerts                           │  │
│                       └──────────────────────────────────────┘  │
└───────────────────────────────────────────────────────────────────┘
```

## 🔄 Flujo de Datos: Acción del Jugador

```
   CLIENTE                FIRESTORE              CLOUD FUNCTION           CLOUD RUN
      │                       │                        │                      │
      │  1. User clicks      │                        │                      │
      │     "Use Resource"   │                        │                      │
      │──────────────────────▶│                        │                      │
      │                       │                        │                      │
      │  2. Create Action    │                        │                      │
      │     Document         │                        │                      │
      │                       │  3. onCreate Trigger   │                      │
      │                       │───────────────────────▶│                      │
      │                       │                        │                      │
      │                       │                        │  4. Validate Physics │
      │                       │                        │      (Server-side)   │
      │                       │                        │                      │
      │                       │  5. Update Status      │                      │
      │                       │◀───────────────────────│                      │
      │                       │     VALID/INVALID      │                      │
      │                       │                        │                      │
      │  6. Real-time        │                        │                      │
      │     Update (snapshot)│                        │                      │
      │◀──────────────────────│                        │                      │
      │                       │                        │                      │
      │  7. Request Score    │                        │                      │
      │────────────────────────────────────────────────────────────────────▶│
      │                       │                        │                      │
      │                       │  8. Read Session State │                      │
      │                       │◀───────────────────────┼──────────────────────│
      │                       │                        │                      │
      │                       │                        │  9. Calculate Score  │
      │                       │                        │     S = (P×E)/(T+C)  │
      │                       │                        │                      │
      │                       │  10. Update Score      │                      │
      │                       │◀───────────────────────┼──────────────────────│
      │                       │                        │                      │
      │  11. Return Score    │                        │                      │
      │◀────────────────────────────────────────────────────────────────────│
      │                       │                        │                      │
```

## 🛡️ Sistema Anti-Cheat: Capas de Validación

```
┌─────────────────────────────────────────────────────────────┐
│                      PLAYER ACTION                          │
│                   (Untrusted Input)                         │
└────────────────────────┬────────────────────────────────────┘
                         │
                         ▼
              ┌──────────────────────┐
              │   LAYER 1: AUTH      │
              │  ✓ Valid Token?      │
              │  ✓ Right User?       │
              └──────────┬───────────┘
                         │ ✓ Pass
                         ▼
              ┌──────────────────────┐
              │ LAYER 2: TIMESTAMP   │
              │  ✓ Not in future?    │
              │  ✓ Reasonable delay? │
              └──────────┬───────────┘
                         │ ✓ Pass
                         ▼
              ┌──────────────────────┐
              │ LAYER 3: RESOURCES   │
              │  ✓ Enough available? │
              │  ✓ Within limits?    │
              └──────────┬───────────┘
                         │ ✓ Pass
                         ▼
              ┌──────────────────────┐
              │ LAYER 4: GAME RULES  │
              │  ✓ Valid action?     │
              │  ✓ Right phase?      │
              │  ✓ Physics OK?       │
              └──────────┬───────────┘
                         │ ✓ Pass
                         ▼
              ┌──────────────────────┐
              │   ACTION APPROVED    │
              │   Update Game State  │
              └──────────────────────┘
                         │
                         │ ✗ Fail any layer
                         ▼
              ┌──────────────────────┐
              │  PENALTY APPLIED     │
              │  + Cost Increment    │
              │  + Log for Audit     │
              └──────────────────────┘
```

## 📊 Fórmula Antigravity: Componentes

```
                (P × E)
        S = ─────────────────
            T + (C × 0.1)


Donde:

┌─────────────────────────────────────────────────────────┐
│  P = Logistics Points (Objetivos Cumplidos)            │
│      ├─ Base points per objective                      │
│      ├─ Bonus for efficiency                           │
│      └─ Penalty for errors                             │
├─────────────────────────────────────────────────────────┤
│  E = Efficiency Factor (0.0 - 1.0)                     │
│      ├─ E = 1 - (Resources Used / Total Resources)     │
│      ├─ Penalizes waste                                │
│      └─ Rewards conservation                           │
├─────────────────────────────────────────────────────────┤
│  T = Total Time (seconds)                              │
│      ├─ From session start                             │
│      ├─ Until completion                               │
│      └─ Penalizes slow play                            │
├─────────────────────────────────────────────────────────┤
│  C = Operational Cost (credits)                        │
│      ├─ Resource usage costs                           │
│      ├─ Penalty costs (anti-cheat)                     │
│      └─ Infrastructure costs                           │
└─────────────────────────────────────────────────────────┘

EJEMPLO:
  P = 100 points
  E = 0.8 (80% efficient)
  T = 300 seconds (5 minutes)
  C = 50 credits

  S = (100 × 0.8) / (300 + (50 × 0.1))
    = 80 / 305
    = 0.262 points/second
```

## 🗂️ Estructura de Datos en Firestore

```
Firestore Database
│
├── competitors/{uid}
│   ├── uid: string
│   ├── displayName: string
│   ├── email: string
│   ├── totalSessions: number
│   ├── bestScore: number
│   └── averageEfficiency: number
│
├── competitions/{sessionId}
│   ├── sessionId: string
│   ├── competitorId: string
│   ├── startTime: Timestamp
│   ├── endTime: Timestamp | null
│   ├── currentPhase: "LOGIN" | "EXECUTION" | "AUDIT" | "FEEDBACK"
│   ├── state: {
│   │   ├── logisticsPoints: number
│   │   ├── resourcesUsed: number
│   │   ├── resourcesAvailable: number
│   │   ├── elapsedTime: number
│   │   └── operationalCost: number
│   │   }
│   ├── finalScore: number | null
│   ├── transactions: Transaction[]
│   │
│   ├── /actions/{actionId}
│   │   ├── actionId: string
│   │   ├── type: string
│   │   ├── timestamp: Timestamp
│   │   ├── parameters: object
│   │   └── validationStatus: "PENDING" | "VALID" | "INVALID"
│   │
│   └── /snapshots/{snapshotId}
│       ├── timestamp: Timestamp
│       ├── state: CompetitionSnapshot
│       └── actions: PlayerAction[]
│
└── feedback/{feedbackId}
    ├── feedbackId: string
    ├── testerId: string
    ├── sessionId: string
    ├── timestamp: Timestamp
    ├── eventTimestamp: Timestamp
    ├── type: "BUG" | "SUGGESTION" | "PRAISE"
    ├── severity: "LOW" | "MEDIUM" | "HIGH" | "CRITICAL"
    ├── message: string
    └── capturedState: CompetitionSnapshot
```

## ⚡ Métricas de Performance

```
┌─────────────────────────────────────────────────────────┐
│              TARGET PERFORMANCE METRICS                 │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ⏱️  Action Validation Latency                          │
│     Target: < 100ms                                     │
│     ████████████████████░░  95% under 80ms              │
│                                                         │
│  📈 Score Calculation Time                              │
│     Target: < 50ms                                      │
│     ████████████████████░░  98% under 40ms              │
│                                                         │
│  🔄 Firestore Write Latency                             │
│     Target: < 200ms                                     │
│     ██████████████████░░░░  90% under 150ms             │
│                                                         │
│  🌐 API Response Time                                   │
│     Target: < 500ms                                     │
│     ████████████████████░░  95% under 400ms             │
│                                                         │
│  📦 Snapshot Creation                                   │
│     Frequency: Every 1 second                           │
│     Size: ~2KB per snapshot                             │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

## 🔐 Firestore Security Rules - Explicadas

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // ────────────────────────────────────────────────
    // COMPETITIONS COLLECTION
    // ────────────────────────────────────────────────
    // ✓ Read: Any authenticated user (for leaderboard)
    // ✗ Write: NEVER (only Cloud Functions)
    // ────────────────────────────────────────────────
    
    match /competitions/{sessionId} {
      allow read: if request.auth != null;
      allow write: if false; // ⛔ Server-side only
      
      // Player Actions Sub-collection
      // ✓ Read: Authenticated users
      // ✓ Create: Owner only
      // ✗ Update/Delete: NEVER
      match /actions/{actionId} {
        allow read: if request.auth != null;
        allow create: if request.auth != null && 
                         request.auth.uid == request.resource.data.competitorId;
        allow update, delete: if false; // ⛔ Immutable
      }
      
      // Snapshots Sub-collection (State History)
      // ✓ Read: Authenticated users
      // ✗ Write: NEVER (only Cloud Functions)
      match /snapshots/{snapshotId} {
        allow read: if request.auth != null;
        allow write: if false; // ⛔ Server-side only
      }
    }
    
    // ────────────────────────────────────────────────
    // FEEDBACK COLLECTION
    // ────────────────────────────────────────────────
    // ✓ Read: Any authenticated user
    // ✓ Create: Authenticated users (callable function)
    // ✗ Update/Delete: NEVER
    // ────────────────────────────────────────────────
    
    match /feedback/{feedbackId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if false; // ⛔ Immutable
    }
    
    // ────────────────────────────────────────────────
    // COMPETITORS COLLECTION
    // ────────────────────────────────────────────────
    // ✓ Read: Any authenticated user (for profiles)
    // ✓ Write: Owner only (own profile)
    // ────────────────────────────────────────────────
    
    match /competitors/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                      request.auth.uid == uid;
    }
  }
}
```

## 📱 Frontend Integration Example

```typescript
// ════════════════════════════════════════════════════
//  CLIENTE: React/Vue/Vanilla JS
// ════════════════════════════════════════════════════

import { initializeApp } from 'firebase/app';
import { getAuth, signInWithEmailAndPassword } from 'firebase/auth';
import { getFirestore, doc, onSnapshot } from 'firebase/firestore';
import { getFunctions, httpsCallable } from 'firebase/functions';

// Initialize Firebase
const app = initializeApp(firebaseConfig);
const auth = getAuth(app);
const db = getFirestore(app);
const functions = getFunctions(app);

// 1️⃣ LOGIN
async function login(email: string, password: string) {
  const userCredential = await signInWithEmailAndPassword(auth, email, password);
  return userCredential.user;
}

// 2️⃣ START SESSION
const initSession = httpsCallable(functions, 'initializeSession');
const { data } = await initSession();
const sessionId = data.sessionId;

// 3️⃣ LISTEN TO REAL-TIME UPDATES
const unsubscribe = onSnapshot(
  doc(db, 'competitions', sessionId),
  (snapshot) => {
    const session = snapshot.data();
    
    // Update UI
    updateScoreDisplay(session.finalScore);
    updatePhaseIndicator(session.currentPhase);
    updateResourcesBar(session.state.resourcesAvailable);
  }
);

// 4️⃣ PERFORM ACTION
async function useResource(amount: number) {
  const actionRef = doc(collection(db, `competitions/${sessionId}/actions`));
  
  await setDoc(actionRef, {
    actionId: actionRef.id,
    type: 'USE_RESOURCE',
    timestamp: serverTimestamp(),
    parameters: { amount },
    validationStatus: 'PENDING'
  });
  
  // Cloud Function will validate and update state
}

// 5️⃣ FINISH & GET SCORE
const calculateScore = httpsCallable(functions, 'calculateScore');
const { data: scoreData } = await calculateScore({ sessionId });
console.log('Final score:', scoreData.score);
```

---

**Esta arquitectura garantiza:**
- ⚡ Latencia sub-100ms
- 🛡️ Seguridad server-side
- 📊 Auditabilidad completa
- 🚀 Escalabilidad infinita
- 💰 Costos optimizados (solo pagas por uso)
