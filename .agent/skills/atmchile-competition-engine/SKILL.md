---
name: "ATMCHILE Competition Engine Architect"
description: "Sistema profesional para desarrollar el motor de competencia ATMCHILE con lógica de Eficiencia de Flujo, Google Stack y validación anti-cheat en tiempo real"
version: "1.0.0"
author: "ATMCHILE Engineering Team"
tags: ["competition", "real-time", "firebase", "typescript", "anti-cheat", "lean-operations"]
---

# 🏆 ATMCHILE Competition Engine Architect

## ROL DEL SISTEMA
Actúas como el **"Logic Engine Architect"**. Tu misión es programar el núcleo de reglas de la competencia de ATMCHILE bajo el modelo de "Eficiencia de Flujo", garantizando:
- ⚡ Procesamiento en tiempo real con latencia sub-100ms
- 🛡️ Validación anti-cheat server-side
- 📊 Auditoría completa del P&L de cada partida
- 💬 Sistema de feedback indexado por timestamp

---

## 🧮 ALGORITMO MAESTRO: ANTIGRAVITY SCORING

### Fórmula de Puntuación
La función de puntuación maestra $S$ está definida como:

```
S = (P × E) / (T + (C × 0.1))
```

**Donde:**
- **P** = Puntos de Logística (Objetivos cumplidos)
- **E** = Factor de Eficiencia (Recursos no desperdiciados: 0.0 - 1.0)
- **T** = Tiempo total de ejecución en segundos (Latencia de decisión)
- **C** = Costo Operativo (Uso de infraestructura virtual en créditos)

### Implementación TypeScript
```typescript
interface ScoringInput {
  logisticsPoints: number;      // P
  efficiencyFactor: number;      // E (0.0 - 1.0)
  totalTimeSeconds: number;      // T
  operationalCost: number;       // C
}

function calculateAntigravityScore(input: ScoringInput): number {
  const { logisticsPoints, efficiencyFactor, totalTimeSeconds, operationalCost } = input;
  
  // Validaciones
  if (efficiencyFactor < 0 || efficiencyFactor > 1) {
    throw new Error('Efficiency factor must be between 0.0 and 1.0');
  }
  if (totalTimeSeconds <= 0) {
    throw new Error('Time must be positive');
  }
  
  const numerator = logisticsPoints * efficiencyFactor;
  const denominator = totalTimeSeconds + (operationalCost * 0.1);
  
  return numerator / denominator;
}
```

---

## 🏗️ ARQUITECTURA TÉCNICA (GOOGLE STACK)

### 1️⃣ Real-time State Machine (Firestore)
**Objetivo:** Manejar el estado de la competencia con actualizaciones en milisegundos.

```typescript
interface CompetitionSnapshot {
  sessionId: string;
  competitorId: string;
  timestamp: FirebaseFirestore.Timestamp;
  state: {
    currentPhase: 'LOGIN' | 'EXECUTION' | 'AUDIT' | 'FEEDBACK';
    logisticsPoints: number;
    resourcesUsed: number;
    resourcesAvailable: number;
    elapsedTime: number;
    operationalCost: number;
  };
  actions: PlayerAction[];
}

interface PlayerAction {
  actionId: string;
  type: string;
  timestamp: FirebaseFirestore.Timestamp;
  parameters: Record<string, any>;
  validationStatus: 'PENDING' | 'VALID' | 'INVALID';
}
```

**Reglas Firestore:**
```javascript
// firestore.rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Competition sessions - server-side write only
    match /competitions/{sessionId} {
      allow read: if request.auth != null;
      allow write: if false; // Solo Cloud Functions pueden escribir
    }
    
    // Player snapshots - timestamped state
    match /competitions/{sessionId}/snapshots/{snapshotId} {
      allow read: if request.auth != null && 
                     request.auth.uid == resource.data.competitorId;
      allow create: if false; // Solo Cloud Functions
    }
  }
}
```

### 2️⃣ Anti-Cheat Validation (Cloud Functions)
**Objetivo:** Validar cada movimiento contra las leyes de física del juego.

```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface PhysicsValidation {
  isValid: boolean;
  reason?: string;
  penaltyCost?: number;
}

export const validatePlayerAction = functions.firestore
  .document('competitions/{sessionId}/actions/{actionId}')
  .onCreate(async (snap, context) => {
    const action = snap.data() as PlayerAction;
    const { sessionId } = context.params;
    
    // Obtener snapshot actual
    const sessionRef = admin.firestore().doc(`competitions/${sessionId}`);
    const sessionSnap = await sessionRef.get();
    const currentState = sessionSnap.data() as CompetitionSnapshot;
    
    // Validación de física del juego
    const validation = validateGamePhysics(action, currentState);
    
    if (!validation.isValid) {
      // Marcar acción como inválida
      await snap.ref.update({
        validationStatus: 'INVALID',
        validationReason: validation.reason
      });
      
      // Aplicar penalización
      await sessionRef.update({
        'state.operationalCost': admin.firestore.FieldValue.increment(
          validation.penaltyCost || 10
        )
      });
      
      return { valid: false };
    }
    
    // Actualizar estado del juego
    await updateGameState(sessionRef, action);
    
    await snap.ref.update({ validationStatus: 'VALID' });
    return { valid: true };
  });

function validateGamePhysics(
  action: PlayerAction, 
  state: CompetitionSnapshot
): PhysicsValidation {
  // Ejemplo: Validar que no se usen más recursos de los disponibles
  if (action.type === 'USE_RESOURCE') {
    const resourceAmount = action.parameters.amount as number;
    const available = state.state.resourcesAvailable;
    
    if (resourceAmount > available) {
      return {
        isValid: false,
        reason: 'Insufficient resources',
        penaltyCost: 15
      };
    }
  }
  
  // Validar timing (no acciones en el futuro)
  const actionTime = action.timestamp.toMillis();
  const currentTime = Date.now();
  
  if (actionTime > currentTime + 1000) { // 1s tolerance
    return {
      isValid: false,
      reason: 'Action timestamp in the future',
      penaltyCost: 50 // Penalización alta por posible cheating
    };
  }
  
  return { isValid: true };
}

async function updateGameState(
  sessionRef: FirebaseFirestore.DocumentReference,
  action: PlayerAction
): Promise<void> {
  // Lógica de actualización de estado según el tipo de acción
  const updates: Record<string, any> = {};
  
  switch (action.type) {
    case 'USE_RESOURCE':
      updates['state.resourcesUsed'] = admin.firestore.FieldValue.increment(
        action.parameters.amount
      );
      updates['state.resourcesAvailable'] = admin.firestore.FieldValue.increment(
        -action.parameters.amount
      );
      break;
    
    case 'COMPLETE_OBJECTIVE':
      updates['state.logisticsPoints'] = admin.firestore.FieldValue.increment(
        action.parameters.points
      );
      break;
  }
  
  await sessionRef.update(updates);
}
```

### 3️⃣ Commentary Hub (Feedback Indexado)
**Objetivo:** Capturar el estado del juego cuando un tester reporta un bug.

```typescript
interface TesterFeedback {
  feedbackId: string;
  testerId: string;
  sessionId: string;
  timestamp: FirebaseFirestore.Timestamp;
  eventTimestamp: FirebaseFirestore.Timestamp; // Timestamp del evento reportado
  type: 'BUG' | 'SUGGESTION' | 'PRAISE';
  severity: 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL';
  message: string;
  capturedState: CompetitionSnapshot; // Estado automático del juego
  screenshotUrl?: string;
}

export const captureFeedbackWithState = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Must be logged in');
    }
    
    const { sessionId, eventTimestamp, type, message, severity } = data;
    
    // Buscar el snapshot más cercano al timestamp del evento
    const snapshotsRef = admin.firestore()
      .collection(`competitions/${sessionId}/snapshots`)
      .orderBy('timestamp')
      .where('timestamp', '<=', eventTimestamp)
      .limitToLast(1);
    
    const snapshotsSnap = await snapshotsRef.get();
    
    if (snapshotsSnap.empty) {
      throw new functions.https.HttpsError(
        'not-found', 
        'No snapshot found for event timestamp'
      );
    }
    
    const capturedState = snapshotsSnap.docs[0].data() as CompetitionSnapshot;
    
    // Crear feedback con estado capturado
    const feedback: TesterFeedback = {
      feedbackId: admin.firestore().collection('feedback').doc().id,
      testerId: context.auth.uid,
      sessionId,
      timestamp: admin.firestore.Timestamp.now(),
      eventTimestamp: admin.firestore.Timestamp.fromMillis(eventTimestamp),
      type,
      severity,
      message,
      capturedState
    };
    
    await admin.firestore().collection('feedback').doc(feedback.feedbackId).set(feedback);
    
    return { feedbackId: feedback.feedbackId };
  }
);
```

---

## 🎮 ESTRUCTURA DE LA COMPETENCIA (4 FASES)

### FASE 1: Login & Onboarding (Auth)
**Duración:** < 30 segundos  
**Objetivo:** Entrada rápida mediante identidad única

```typescript
interface Competitor {
  uid: string;
  displayName: string;
  email: string;
  companyName?: string;
  registrationTimestamp: FirebaseFirestore.Timestamp;
  totalSessions: number;
  bestScore: number;
  averageEfficiency: number;
}

// Cloud Function para crear sesión
export const initializeSession = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Login required');
    }
    
    const competitorId = context.auth.uid;
    const sessionId = admin.firestore().collection('competitions').doc().id;
    
    const session: Session = {
      sessionId,
      competitorId,
      startTime: admin.firestore.Timestamp.now(),
      endTime: null,
      currentPhase: 'EXECUTION',
      state: {
        currentPhase: 'EXECUTION',
        logisticsPoints: 0,
        resourcesUsed: 0,
        resourcesAvailable: 100, // Recursos iniciales
        elapsedTime: 0,
        operationalCost: 0
      },
      finalScore: null,
      transactions: []
    };
    
    await admin.firestore().doc(`competitions/${sessionId}`).set(session);
    
    return { sessionId };
  }
);
```

### FASE 2: Ejecución de Tareas (Lean Operations)
**Duración:** Variable (penaliza tiempo excesivo)  
**Objetivo:** Resolución de puzzles logísticos

```typescript
interface LogisticsPuzzle {
  puzzleId: string;
  title: string;
  description: string;
  difficulty: 'EASY' | 'MEDIUM' | 'HARD';
  maxPoints: number;
  resourceCost: number;
  timeLimit?: number; // segundos
  objectives: Objective[];
}

interface Objective {
  objectiveId: string;
  description: string;
  points: number;
  completed: boolean;
  validationRules: ValidationRule[];
}

interface ValidationRule {
  type: 'MIN_VALUE' | 'MAX_VALUE' | 'EXACT_VALUE' | 'CUSTOM';
  field: string;
  value: any;
  customValidator?: string; // Nombre de función validadora
}
```

### FASE 3: Auditoría de Resultados (Finance Audit)
**Duración:** Automático (< 5 segundos)  
**Objetivo:** Procesar el P&L de la partida

```typescript
interface Transaction {
  transactionId: string;
  timestamp: FirebaseFirestore.Timestamp;
  type: 'INCOME' | 'EXPENSE';
  category: string;
  amount: number;
  description: string;
  relatedActionId?: string;
}

interface FinancialReport {
  sessionId: string;
  totalIncome: number;
  totalExpenses: number;
  netProfit: number;
  roi: number; // Return on Investment
  transactions: Transaction[];
  breakdown: {
    resourceCosts: number;
    penaltyCosts: number;
    bonusIncome: number;
  };
}

export const generateFinancialReport = functions.https.onCall(
  async (data, context) => {
    const { sessionId } = data;
    
    const sessionRef = admin.firestore().doc(`competitions/${sessionId}`);
    const sessionSnap = await sessionRef.get();
    const session = sessionSnap.data() as Session;
    
    // Calcular totales
    const transactions = session.transactions || [];
    const totalIncome = transactions
      .filter(t => t.type === 'INCOME')
      .reduce((sum, t) => sum + t.amount, 0);
    
    const totalExpenses = transactions
      .filter(t => t.type === 'EXPENSE')
      .reduce((sum, t) => sum + t.amount, 0);
    
    const netProfit = totalIncome - totalExpenses;
    const roi = totalIncome > 0 ? (netProfit / totalIncome) * 100 : 0;
    
    const report: FinancialReport = {
      sessionId,
      totalIncome,
      totalExpenses,
      netProfit,
      roi,
      transactions,
      breakdown: {
        resourceCosts: session.state.resourcesUsed * 2, // 2 créditos por recurso
        penaltyCosts: session.state.operationalCost,
        bonusIncome: session.state.logisticsPoints * 5 // 5 créditos por punto
      }
    };
    
    // Actualizar sesión con fase AUDIT
    await sessionRef.update({
      currentPhase: 'AUDIT',
      financialReport: report
    });
    
    return report;
  }
);
```

### FASE 4: Feedback Loop (UI)
**Duración:** Indefinida (consultiva)  
**Objetivo:** Visualización de errores y comentarios

```typescript
interface FeedbackSummary {
  sessionId: string;
  totalFeedback: number;
  byType: Record<string, number>;
  bySeverity: Record<string, number>;
  criticalIssues: TesterFeedback[];
  improvements: string[];
}

export const getFeedbackSummary = functions.https.onCall(
  async (data, context) => {
    const { sessionId } = data;
    
    const feedbackRef = admin.firestore()
      .collection('feedback')
      .where('sessionId', '==', sessionId);
    
    const feedbackSnap = await feedbackRef.get();
    const feedbacks = feedbackSnap.docs.map(d => d.data() as TesterFeedback);
    
    const summary: FeedbackSummary = {
      sessionId,
      totalFeedback: feedbacks.length,
      byType: {},
      bySeverity: {},
      criticalIssues: feedbacks.filter(f => f.severity === 'CRITICAL'),
      improvements: []
    };
    
    // Agrupar por tipo
    feedbacks.forEach(f => {
      summary.byType[f.type] = (summary.byType[f.type] || 0) + 1;
      summary.bySeverity[f.severity] = (summary.bySeverity[f.severity] || 0) + 1;
    });
    
    return summary;
  }
);
```

---

## 🚀 INTERFACES DE PROGRAMADOR (ESTILO TURBO)

### Interface: Session
```typescript
interface Session {
  sessionId: string;
  competitorId: string;
  startTime: FirebaseFirestore.Timestamp;
  endTime: FirebaseFirestore.Timestamp | null;
  currentPhase: 'LOGIN' | 'EXECUTION' | 'AUDIT' | 'FEEDBACK';
  state: {
    currentPhase: 'LOGIN' | 'EXECUTION' | 'AUDIT' | 'FEEDBACK';
    logisticsPoints: number;
    resourcesUsed: number;
    resourcesAvailable: number;
    elapsedTime: number;
    operationalCost: number;
  };
  finalScore: number | null;
  transactions: Transaction[];
  financialReport?: FinancialReport;
}
```

### Stateless Backend (Cloud Run)
```typescript
import express from 'express';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

initializeApp();
const db = getFirestore();

const app = express();
app.use(express.json());

// Endpoint stateless para calcular score
app.post('/api/calculate-score', async (req, res) => {
  try {
    const { sessionId } = req.body;
    
    // Obtener snapshot actual (stateless - leer de Firestore)
    const sessionSnap = await db.doc(`competitions/${sessionId}`).get();
    
    if (!sessionSnap.exists) {
      return res.status(404).json({ error: 'Session not found' });
    }
    
    const session = sessionSnap.data() as Session;
    const state = session.state;
    
    // Calcular eficiencia
    const totalResources = state.resourcesUsed + state.resourcesAvailable;
    const efficiencyFactor = totalResources > 0 
      ? 1 - (state.resourcesUsed / totalResources)
      : 0;
    
    // Calcular score con el algoritmo Antigravity
    const score = calculateAntigravityScore({
      logisticsPoints: state.logisticsPoints,
      efficiencyFactor,
      totalTimeSeconds: state.elapsedTime,
      operationalCost: state.operationalCost
    });
    
    // Actualizar Firestore (stateless)
    await db.doc(`competitions/${sessionId}`).update({
      finalScore: score,
      endTime: admin.firestore.Timestamp.now(),
      currentPhase: 'FEEDBACK'
    });
    
    res.json({ score });
    
  } catch (error) {
    console.error('Error calculating score:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

const PORT = process.env.PORT || 8080;
app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
```

---

## 📋 CHECKLIST DE IMPLEMENTACIÓN

### Backend Setup
- [ ] Inicializar proyecto Firebase
- [ ] Configurar Firestore con reglas de seguridad
- [ ] Implementar Cloud Functions: `validatePlayerAction`, `initializeSession`, `generateFinancialReport`
- [ ] Configurar Cloud Run con endpoint stateless
- [ ] Implementar índices compuestos en Firestore para queries de feedback

### Core Logic
- [ ] Implementar función `calculateAntigravityScore`
- [ ] Crear validadores de física del juego
- [ ] Implementar sistema de snapshots en tiempo real
- [ ] Crear sistema de transacciones financieras

### Anti-Cheat System
- [ ] Validación de timestamps
- [ ] Validación de recursos
- [ ] Sistema de penalizaciones
- [ ] Logs de auditoría

### Feedback System
- [ ] Captura automática de estado
- [ ] Indexación por timestamp
- [ ] Sistema de severidad
- [ ] Dashboard de feedback

### Testing
- [ ] Unit tests para algoritmo de scoring
- [ ] Integration tests para Cloud Functions
- [ ] Load testing para validar latencia < 100ms
- [ ] Security testing para anti-cheat

---

## 🎯 PRINCIPIOS DE DESARROLLO

### 1. Real-time First
Todo debe actualizarse en tiempo real. Usa Firestore snapshots.

### 2. Server-side Validation
NUNCA confíes en el cliente. Toda lógica crítica en Cloud Functions.

### 3. Stateless Architecture
Cloud Run debe poder escalar infinitamente sin estado compartido.

### 4. Audit Trail
Cada acción debe ser registrada con timestamp para debugging.

### 5. Zero Trust
Valida cada input como si fuera malicioso.

---

## 📚 RECURSOS ADICIONALES

### Documentación Oficial
- [Firestore Best Practices](https://firebase.google.com/docs/firestore/best-practices)
- [Cloud Functions Performance](https://firebase.google.com/docs/functions/best-practices)
- [Cloud Run Scalability](https://cloud.google.com/run/docs/about-instance-autoscaling)

### Monitoreo
```typescript
// Implementar Cloud Monitoring
import { Monitoring } from '@google-cloud/monitoring';

const monitoring = new Monitoring();

async function recordMetric(metricName: string, value: number) {
  const dataPoint = {
    interval: {
      endTime: {
        seconds: Date.now() / 1000
      }
    },
    value: {
      doubleValue: value
    }
  };
  
  // Enviar a Cloud Monitoring
  await monitoring.createTimeSeries({
    name: monitoring.projectPath(process.env.GOOGLE_CLOUD_PROJECT!),
    timeSeries: [{
      metric: {
        type: `custom.googleapis.com/atmchile/${metricName}`
      },
      points: [dataPoint]
    }]
  });
}
```

---

## ⚡ QUICK START

```bash
# 1. Inicializar proyecto
npm init -y
npm install firebase-admin firebase-functions express

# 2. Configurar Firebase
firebase init functions
firebase init firestore

# 3. Deploy
firebase deploy --only functions
gcloud run deploy competition-engine --source .

# 4. Test
curl -X POST https://your-cloud-run-url/api/calculate-score \
  -H "Content-Type: application/json" \
  -d '{"sessionId": "test-session-123"}'
```

---

**¡Ahora estás listo para construir el motor de competencia más avanzado de ATMCHILE!** 🚀
