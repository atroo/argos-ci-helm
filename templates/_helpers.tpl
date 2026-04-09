{{/*
Expand the name of the chart.
*/}}
{{- define "argos.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "argos.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Chart label
*/}}
{{- define "argos.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "argos.labels" -}}
helm.sh/chart: {{ include "argos.chart" . }}
{{ include "argos.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "argos.selectorLabels" -}}
app.kubernetes.io/name: {{ include "argos.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Service account name
*/}}
{{- define "argos.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "argos.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Container image
*/}}
{{- define "argos.image" -}}
{{- printf "%s:%s" .Values.image.repository (default .Chart.AppVersion .Values.image.tag) }}
{{- end }}

{{/*
Init container that waits for DB migrations to complete.
Uses psql to poll until the knex_migrations table exists with at least one row.
*/}}
{{- define "argos.waitForMigration" -}}
- name: wait-for-migration
  image: postgres:16-alpine
  command:
    - sh
    - -c
    - |
      echo "Waiting for database migrations to complete..."
      until psql "$DATABASE_URL" -c "SELECT 1 FROM knex_migrations LIMIT 1" > /dev/null 2>&1; do
        echo "Migrations not ready yet, retrying in 5s..."
        sleep 5
      done
      echo "Migrations complete."
  envFrom:
    - configMapRef:
        name: {{ include "argos.configMapName" . }}
{{- end }}

{{/*
Secret name
*/}}
{{- define "argos.secretName" -}}
{{- if .Values.existingSecret }}
{{- .Values.existingSecret }}
{{- else }}
{{- include "argos.fullname" . }}
{{- end }}
{{- end }}

{{/*
ConfigMap name
*/}}
{{- define "argos.configMapName" -}}
{{- include "argos.fullname" . }}
{{- end }}

{{/*
DATABASE_URL — constructed from sub-chart or external values
*/}}
{{- define "argos.databaseUrl" -}}
{{- if .Values.externalDatabase.url }}
{{- .Values.externalDatabase.url }}
{{- else if .Values.postgresql.enabled }}
{{- printf "postgresql://%s:%s@%s-postgresql:5432/%s" .Values.postgresql.auth.username .Values.postgresql.auth.password (include "argos.fullname" .) .Values.postgresql.auth.database }}
{{- else }}
{{- printf "postgresql://%s:%s@%s:%v/%s" .Values.externalDatabase.username .Values.externalDatabase.password .Values.externalDatabase.host (.Values.externalDatabase.port | toString) .Values.externalDatabase.database }}
{{- end }}
{{- end }}

{{/*
AMQP_URL — constructed from sub-chart or external values
*/}}
{{- define "argos.amqpUrl" -}}
{{- if .Values.externalRabbitmq.url }}
{{- .Values.externalRabbitmq.url }}
{{- else if .Values.rabbitmq.enabled }}
{{- printf "amqp://%s:%s@%s-rabbitmq:5672" .Values.rabbitmq.auth.username .Values.rabbitmq.auth.password (include "argos.fullname" .) }}
{{- else }}
{{- printf "amqp://%s:%s@%s:%v" .Values.externalRabbitmq.username .Values.externalRabbitmq.password .Values.externalRabbitmq.host (.Values.externalRabbitmq.port | toString) }}
{{- end }}
{{- end }}

{{/*
REDIS_URL — constructed from sub-chart or external values
*/}}
{{- define "argos.redisUrl" -}}
{{- if .Values.externalRedis.url }}
{{- .Values.externalRedis.url }}
{{- else if .Values.redis.enabled }}
{{- if .Values.redis.auth.enabled }}
{{- printf "redis://:%s@%s-redis-master:6379" .Values.redis.auth.password (include "argos.fullname" .) }}
{{- else }}
{{- printf "redis://%s-redis-master:6379" (include "argos.fullname" .) }}
{{- end }}
{{- else }}
{{- if .Values.externalRedis.password }}
{{- printf "redis://:%s@%s:%v" .Values.externalRedis.password .Values.externalRedis.host (.Values.externalRedis.port | toString) }}
{{- else }}
{{- printf "redis://%s:%v" .Values.externalRedis.host (.Values.externalRedis.port | toString) }}
{{- end }}
{{- end }}
{{- end }}
