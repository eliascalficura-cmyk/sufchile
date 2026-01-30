# ATMCHILE Competition Engine - Example Implementation

## Estructura de Proyecto Recomendada

```
atmchile-competition/
├── functions/                  # Cloud Functions
│   ├── src/
│   │   ├── index.ts           # Entry point
│   │   ├── validators/        # Anti-cheat validators
│   │   ├── scoring/           # Scoring algorithms
│   │   └── feedback/          # Feedback system
│   ├── package.json
│   └── tsconfig.json
├── cloud-run/                 # Stateless API
│   ├── src/
│   │   └── server.ts
│   ├── Dockerfile
│   └── package.json
├── firestore.rules            # Security rules
├── firestore.indexes.json     # Database indexes
└── README.md
```

## Ejemplo de Uso: Crear Sesión de Competencia

```typescript
// Cliente (Frontend)
import { getFunctions, httpsCallable } from 'firebase/functions';

const functions = getFunctions();
const initSession = httpsCallable(functions, 'initializeSession');

async function startCompetition() {
  try {
    const result = await initSession();
    const { sessionId } = result.data;
    
    console.log('Session started:', sessionId);
    
    // Escuchar cambios en tiempo real
    const unsubscribe = onSnapshot(
      doc(db, 'competitions', sessionId),
      (snapshot) => {
        const session = snapshot.data();
        console.log('Current score:', session.finalScore);
        console.log('Phase:', session.currentPhase);
      }
    );
    
    return { sessionId, unsubscribe };
  } catch (error) {
    console.error('Error starting competition:', error);
  }
}
```

## Ejemplo: Enviar Acción de Jugador

```typescript
// Cliente
async function performAction(sessionId: string, actionType: string, params: any) {
  const actionRef = doc(collection(db, `competitions/${sessionId}/actions`));
  
  await setDoc(actionRef, {
    actionId: actionRef.id,
    type: actionType,
    timestamp: serverTimestamp(),
    parameters: params,
    validationStatus: 'PENDING'
  });
  
  // Cloud Function automáticamente validará la acción
  console.log('Action submitted for validation');
}

// Ejemplo de uso
await performAction(sessionId, 'USE_RESOURCE', { amount: 10 });
await performAction(sessionId, 'COMPLETE_OBJECTIVE', { 
  objectiveId: 'obj-123',
  points: 50 
});
```

## Ejemplo: Reportar Bug con Estado Capturado

```typescript
async function reportBug(sessionId: string, message: string, eventTimestamp: number) {
  const captureFeedback = httpsCallable(functions, 'captureFeedbackWithState');
  
  const result = await captureFeedback({
    sessionId,
    eventTimestamp,
    type: 'BUG',
    severity: 'HIGH',
    message
  });
  
  console.log('Feedback captured with ID:', result.data.feedbackId);
}
```

## Dashboard de Administración

```typescript
// Ver todas las sesiones activas
const activeSessions = await getDocs(
  query(
    collection(db, 'competitions'),
    where('currentPhase', 'in', ['EXECUTION', 'AUDIT']),
    orderBy('startTime', 'desc')
  )
);

activeSessions.forEach(doc => {
  const session = doc.data();
  console.log(`Session ${doc.id}:`, {
    competitor: session.competitorId,
    phase: session.currentPhase,
    score: session.finalScore,
    elapsed: session.state.elapsedTime
  });
});
```

## Métricas de Monitoreo

```typescript
// functions/src/monitoring.ts
import { Monitoring } from '@google-cloud/monitoring';

export async function trackCompetitionMetric(
  metricName: string,
  value: number,
  labels?: Record<string, string>
) {
  const monitoring = new Monitoring();
  
  await monitoring.createTimeSeries({
    name: monitoring.projectPath(process.env.GCLOUD_PROJECT!),
    timeSeries: [{
      metric: {
        type: `custom.googleapis.com/atmchile/competition/${metricName}`,
        labels
      },
      resource: {
        type: 'global',
        labels: {
          project_id: process.env.GCLOUD_PROJECT!
        }
      },
      points: [{
        interval: {
          endTime: { seconds: Date.now() / 1000 }
        },
        value: { doubleValue: value }
      }]
    }]
  });
}

// Uso
await trackCompetitionMetric('score', finalScore, {
  competitorId: session.competitorId,
  phase: 'COMPLETED'
});
```
