# 🚀 ATMCHILE Competition Engine - Quick Reference

> **Guía rápida de consulta para desarrollo con IA Agents**

## 📖 NAVEGACIÓN RÁPIDA

| Documento | Propósito | Cuándo Usarlo |
|-----------|-----------|---------------|
| **[README.md](README.md)** | Vista general y navegación | Primer contacto con la skill |
| **[SKILL.md](SKILL.md)** | Documentación técnica completa | Desarrollo principal |
| **[ARCHITECTURE.md](ARCHITECTURE.md)** | Diagramas y arquitectura visual | Entender el flujo del sistema |
| **[VALIDATION.md](VALIDATION.md)** | Checklist de testing y deploy | Antes de producción |
| **[examples/EXAMPLES.md](examples/EXAMPLES.md)** | Código de ejemplo | Implementación práctica |
| **[resources/RESOURCES.md](resources/RESOURCES.md)** | Links y troubleshooting | Debugging y referencias |
| **[scripts/setup.sh](scripts/setup.sh)** | Script de inicialización | Setup de nuevo proyecto |

---

## ⚡ COMANDOS RÁPIDOS

### Setup Inicial
```bash
# 1. Clonar skill
# (Ya está en .agent/skills/atmchile-competition-engine/)

# 2. Ejecutar setup
chmod +x .agent/skills/atmchile-competition-engine/scripts/setup.sh
./.agent/skills/atmchile-competition-engine/scripts/setup.sh

# 3. Instalar dependencias
cd functions && npm install
cd ../cloud-run && npm install
```

### Desarrollo Local
```bash
# Iniciar emuladores
firebase emulators:start

# In otro terminal: watch mode
cd functions && npm run build:watch

# Logs en tiempo real
firebase functions:log
```

### Testing
```bash
# Unit tests
npm test

# Integration tests
npm run test:integration

# Coverage
npm run test:coverage

# Security rules
firebase emulators:exec --only firestore "npm run test:rules"
```

### Deployment
```bash
# Deploy functions
firebase deploy --only functions

# Deploy rules
firebase deploy --only firestore:rules

# Deploy Cloud Run
gcloud run deploy competition-api --source ./cloud-run
```

---

## 🧮 FÓRMULA ANTIGRAVITY (REFERENCIA RÁPIDA)

```typescript
S = (P × E) / (T + (C × 0.1))

// Ejemplo:
const score = calculateAntigravityScore({
  logisticsPoints: 100,      // P
  efficiencyFactor: 0.8,     // E
  totalTimeSeconds: 300,     // T
  operationalCost: 50        // C
});
// Result: 0.262
```

---

## 📋 INTERFACES CORE (COPIAR Y PEGAR)

```typescript
// Competitor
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

// Session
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
}

// Transaction
interface Transaction {
  transactionId: string;
  timestamp: FirebaseFirestore.Timestamp;
  type: 'INCOME' | 'EXPENSE';
  category: string;
  amount: number;
  description: string;
  relatedActionId?: string;
}

// Feedback
interface TesterFeedback {
  feedbackId: string;
  testerId: string;
  sessionId: string;
  timestamp: FirebaseFirestore.Timestamp;
  eventTimestamp: FirebaseFirestore.Timestamp;
  type: 'BUG' | 'SUGGESTION' | 'PRAISE';
  severity: 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL';
  message: string;
  capturedState: CompetitionSnapshot;
}
```

---

## 🔥 FIRESTORE PATHS (REFERENCIA)

```
/competitors/{uid}
/competitions/{sessionId}
/competitions/{sessionId}/actions/{actionId}
/competitions/{sessionId}/snapshots/{snapshotId}
/feedback/{feedbackId}
```

---

## 🎯 CLOUD FUNCTIONS (LISTA COMPLETA)

```typescript
// Triggers
exports.validatePlayerAction        // onCreate action -> validate
exports.createSnapshot              // Timer -> snapshot state
exports.updateLeaderboard           // onUpdate session -> leaderboard

// Callables
exports.initializeSession           // User -> start session
exports.generateFinancialReport     // User -> get P&L
exports.captureFeedbackWithState    // User -> report bug
exports.calculateScore              // User -> get score
exports.getLeaderboard              // User -> view rankings
```

---

## 🌐 CLOUD RUN ENDPOINTS

```
POST   /api/calculate-score
GET    /api/leaderboard
POST   /api/generate-report
GET    /api/session/:sessionId
GET    /api/health
```

---

## 🛡️ VALIDACIONES ANTI-CHEAT (CHECKLIST)

- [ ] ✓ Timestamp no en el futuro
- [ ] ✓ Recursos disponibles suficientes
- [ ] ✓ Acción válida para la fase actual
- [ ] ✓ Usuario autenticado
- [ ] ✓ Parámetros dentro de límites
- [ ] ✓ Velocidad de acciones razonable
- [ ] ✓ Secuencia de acciones lógica

---

## 📊 MÉTRICAS DE PERFORMANCE (TARGETS)

```
Validation Latency:  < 100ms (P95)
Score Calculation:   < 50ms (P95)
Firestore Write:     < 200ms (P95)
API Response:        < 500ms (P95)
Snapshot Frequency:  1 per second
```

---

## 🔐 FIRESTORE RULES (RESUMEN)

```javascript
// Competitions: Read ✓ | Write ✗ (solo Functions)
match /competitions/{sessionId} {
  allow read: if request.auth != null;
  allow write: if false;
  
  // Actions: Read ✓ | Create ✓ (owner) | Update/Delete ✗
  match /actions/{actionId} {
    allow read: if request.auth != null;
    allow create: if request.auth.uid == resource.data.competitorId;
  }
  
  // Snapshots: Read ✓ | Write ✗ (solo Functions)
  match /snapshots/{snapshotId} {
    allow read: if request.auth != null;
    allow write: if false;
  }
}

// Feedback: Read ✓ | Create ✓ | Update/Delete ✗
match /feedback/{feedbackId} {
  allow read: if request.auth != null;
  allow create: if request.auth != null;
  allow write: if false;
}

// Competitors: Read ✓ | Write ✓ (own profile)
match /competitors/{uid} {
  allow read: if request.auth != null;
  allow write: if request.auth.uid == uid;
}
```

---

## 🚨 PASOS CRÍTICOS (NO OLVIDAR)

### 1️⃣ Antes de Deploy
```bash
# Tests
npm test

# Lint
npm run lint

# Build
npm run build

# Security
npm audit
```

### 2️⃣ Después de Deploy
```bash
# Verificar logs
firebase functions:log

# Test endpoint
curl https://your-function-url

# Verificar métricas
gcloud monitoring dashboards list
```

### 3️⃣ Monitoreo Continuo
- [ ] Cloud Monitoring dashboard activo
- [ ] Alertas configuradas
- [ ] Logs centralizados
- [ ] Presupuesto de costos configurado

---

## 💡 TIPS PARA TRABAJAR CON IA AGENTS

### ✅ DO's
```
✓ "Usa la skill ATMCHILE Competition Engine para implementar X"
✓ "Sigue la arquitectura definida en SKILL.md"
✓ "Aplica el patrón de validación anti-cheat"
✓ "Implementa siguiendo las interfaces de SKILL.md"
```

### ❌ DON'Ts
```
✗ "Implementa un sistema de scoring" (muy vago)
✗ No mencionar la skill cuando trabajes en este proyecto
✗ Pedir implementaciones que violen los principios
✗ Ignorar las validaciones de seguridad
```

### 🎯 Ejemplos de Prompts Efectivos

**Crear nueva feature:**
```
"Usando la skill ATMCHILE Competition Engine Architect, 
implementa un sistema de logros que otorgue badges cuando 
un competidor alcance ciertos hitos de score. Debe seguir 
los principios de validación server-side y usar Firestore 
para persistencia."
```

**Debugging:**
```
"Tengo un error en la validación anti-cheat. Revisa 
VALIDATION.md de la skill ATMCHILE Competition Engine 
y ayúdame a diagnosticar por qué las acciones están 
siendo marcadas como INVALID incorrectamente."
```

**Optimización:**
```
"Siguiendo las métricas de performance de la skill 
ATMCHILE Competition Engine (< 100ms para validación), 
optimiza la función validateGamePhysics para reducir 
latencia."
```

---

## 📞 TROUBLESHOOTING RÁPIDO

| Error | Solución Rápida |
|-------|----------------|
| Permission denied | Verificar Firestore rules |
| Function timeout | Aumentar `timeoutSeconds` |
| High latency | Agregar índices en Firestore |
| Invalid auth | Verificar token de Firebase Auth |
| Quota exceeded | Implementar batching |
| CORS error | Configurar Cloud Run CORS |

Ver [resources/RESOURCES.md](resources/RESOURCES.md) para más detalles.

---

## 🎓 LEARNING PATH

1. **Día 1:** Leer README.md + SKILL.md
2. **Día 2:** Estudiar ARCHITECTURE.md + visuals
3. **Día 3:** Implementar ejemplos de EXAMPLES.md
4. **Día 4:** Ejecutar setup.sh y crear proyecto local
5. **Día 5:** Implementar validaciones anti-cheat
6. **Día 6:** Implementar sistema de scoring
7. **Día 7:** Completar VALIDATION.md checklist

---

## 📦 ESTRUCTURA DE ARCHIVOS DEL SKILL

```
.agent/skills/atmchile-competition-engine/
├── README.md                 # 👈 Start here
├── SKILL.md                  # 📚 Full documentation
├── ARCHITECTURE.md           # 🏗️ Visual diagrams
├── VALIDATION.md             # ✅ Testing checklist
├── QUICKREF.md              # ⚡ This file
├── examples/
│   └── EXAMPLES.md          # 💡 Code examples
├── resources/
│   └── RESOURCES.md         # 🔗 Links & debugging
└── scripts/
    └── setup.sh             # 🚀 Auto setup
```

---

## 🎯 SIGUIENTE PASO

```bash
# Si es tu primera vez
cat .agent/skills/atmchile-competition-engine/README.md

# Si vas a implementar
cat .agent/skills/atmchile-competition-engine/SKILL.md

# Si vas a deployar
cat .agent/skills/atmchile-competition-engine/VALIDATION.md

# Si necesitas ejemplos
cat .agent/skills/atmchile-competition-engine/examples/EXAMPLES.md
```

---

**¡Este es tu centro de comando para el desarrollo profesional del motor ATMCHILE!** 🏆

Guarda este archivo como bookmark y consúltalo frecuentemente durante el desarrollo.
