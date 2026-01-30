#!/bin/bash

# ATMCHILE Competition Engine - Quick Setup Script
# Este script inicializa un proyecto completo con la arquitectura recomendada

set -e

echo "🚀 Iniciando setup de ATMCHILE Competition Engine..."

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 1. Verificar requisitos
echo -e "${YELLOW}📋 Verificando requisitos...${NC}"

if ! command -v node &> /dev/null; then
    echo -e "${RED}❌ Node.js no está instalado${NC}"
    exit 1
fi

if ! command -v firebase &> /dev/null; then
    echo -e "${YELLOW}⚠️  Firebase CLI no encontrado. Instalando...${NC}"
    npm install -g firebase-tools
fi

if ! command -v gcloud &> /dev/null; then
    echo -e "${RED}❌ Google Cloud SDK no está instalado${NC}"
    echo "Instala desde: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

echo -e "${GREEN}✅ Requisitos verificados${NC}"

# 2. Crear estructura de proyecto
echo -e "${YELLOW}📁 Creando estructura de proyecto...${NC}"

PROJECT_NAME=${1:-"atmchile-competition"}

mkdir -p $PROJECT_NAME/{functions/src/{validators,scoring,feedback},cloud-run/src,scripts}
cd $PROJECT_NAME

# 3. Inicializar Firebase Functions
echo -e "${YELLOW}🔥 Configurando Firebase Functions...${NC}"

cat > functions/package.json << 'EOF'
{
  "name": "atmchile-competition-functions",
  "version": "1.0.0",
  "engines": {
    "node": "18"
  },
  "scripts": {
    "build": "tsc",
    "serve": "npm run build && firebase emulators:start --only functions",
    "shell": "npm run build && firebase functions:shell",
    "deploy": "firebase deploy --only functions",
    "logs": "firebase functions:log"
  },
  "dependencies": {
    "firebase-admin": "^12.0.0",
    "firebase-functions": "^4.5.0"
  },
  "devDependencies": {
    "@types/node": "^20.0.0",
    "typescript": "^5.0.0"
  }
}
EOF

cat > functions/tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "module": "commonjs",
    "noImplicitReturns": true,
    "noUnusedLocals": true,
    "outDir": "lib",
    "sourceMap": true,
    "strict": true,
    "target": "es2017",
    "esModuleInterop": true
  },
  "compileOnSave": true,
  "include": ["src"]
}
EOF

# 4. Crear TypeScript base para Functions
cat > functions/src/index.ts << 'EOF'
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

admin.initializeApp();

export * from './validators/actionValidator';
export * from './scoring/scoreCalculator';
export * from './feedback/feedbackCapture';

export const healthCheck = functions.https.onRequest((req, res) => {
  res.json({ status: 'healthy', timestamp: Date.now() });
});
EOF

# 5. Configurar Cloud Run
echo -e "${YELLOW}☁️  Configurando Cloud Run...${NC}"

cat > cloud-run/package.json << 'EOF'
{
  "name": "atmchile-competition-api",
  "version": "1.0.0",
  "scripts": {
    "start": "node dist/server.js",
    "dev": "ts-node src/server.ts",
    "build": "tsc"
  },
  "dependencies": {
    "express": "^4.18.2",
    "firebase-admin": "^12.0.0",
    "cors": "^2.8.5"
  },
  "devDependencies": {
    "@types/express": "^4.17.20",
    "@types/node": "^20.0.0",
    "ts-node": "^10.9.1",
    "typescript": "^5.0.0"
  }
}
EOF

cat > cloud-run/Dockerfile << 'EOF'
FROM node:18-alpine

WORKDIR /app

COPY package*.json ./
RUN npm ci --only=production

COPY dist ./dist

ENV PORT=8080

CMD ["npm", "start"]
EOF

# 6. Firestore Rules
cat > firestore.rules << 'EOF'
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Competitions - Read only for authenticated users
    match /competitions/{sessionId} {
      allow read: if request.auth != null;
      allow write: if false; // Solo Cloud Functions
      
      // Player actions
      match /actions/{actionId} {
        allow read: if request.auth != null;
        allow create: if request.auth != null && 
                         request.auth.uid == request.resource.data.competitorId;
        allow update, delete: if false;
      }
      
      // Snapshots (state history)
      match /snapshots/{snapshotId} {
        allow read: if request.auth != null;
        allow write: if false; // Solo Cloud Functions
      }
    }
    
    // Feedback
    match /feedback/{feedbackId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if false;
    }
    
    // Competitors (profiles)
    match /competitors/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
EOF

# 7. Firestore Indexes
cat > firestore.indexes.json << 'EOF'
{
  "indexes": [
    {
      "collectionGroup": "competitions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "currentPhase", "order": "ASCENDING" },
        { "fieldPath": "startTime", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "feedback",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "sessionId", "order": "ASCENDING" },
        { "fieldPath": "timestamp", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "snapshots",
      "queryScope": "COLLECTION_GROUP",
      "fields": [
        { "fieldPath": "timestamp", "order": "ASCENDING" }
      ]
    }
  ]
}
EOF

# 8. README
cat > README.md << 'EOF'
# ATMCHILE Competition Engine

Motor de competencia profesional con:
- ⚡ Real-time state management (Firestore)
- 🛡️ Anti-cheat validation (Cloud Functions)
- 📊 Financial audit system
- 💬 Feedback system con state capture

## Quick Start

```bash
# Install dependencies
cd functions && npm install
cd ../cloud-run && npm install

# Start local emulators
firebase emulators:start

# Deploy to production
./scripts/deploy.sh
```

## Architecture

Ver `.agent/skills/atmchile-competition-engine/SKILL.md` para documentación completa.
EOF

echo -e "${GREEN}✅ Estructura de proyecto creada${NC}"

# 9. Instrucciones finales
echo ""
echo -e "${GREEN}🎉 ¡Setup completado!${NC}"
echo ""
echo "Próximos pasos:"
echo "1. cd $PROJECT_NAME"
echo "2. firebase login"
echo "3. firebase init (selecciona tu proyecto)"
echo "4. cd functions && npm install"
echo "5. firebase emulators:start"
echo ""
echo -e "${YELLOW}📖 Ver documentación completa en .agent/skills/atmchile-competition-engine/SKILL.md${NC}"
