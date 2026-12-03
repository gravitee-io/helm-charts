{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "gravitee.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "gravitee.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified gateway name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "gravitee.api.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if .Values.fullnameOverride -}}
{{- printf "%s-%s" .Values.fullnameOverride .Values.api.name | trunc 63 | trimSuffix "-" -}}
{{- else if contains $name .Release.Name -}}
{{- printf "%s-%s" .Release.Name .Values.api.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s-%s" .Release.Name $name .Values.api.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Create a default fully qualified gateway name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "gravitee.ui.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if .Values.fullnameOverride -}}
{{- printf "%s-%s" .Values.fullnameOverride .Values.ui.name | trunc 63 | trimSuffix "-" -}}
{{- else if contains $name .Release.Name -}}
{{- printf "%s-%s" .Release.Name .Values.ui.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s-%s" .Release.Name $name .Values.ui.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Create a default fully qualified swagger generator name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "gravitee.generator.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- printf "%s-%s" .Release.Name .Values.generator.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s-%s" .Release.Name $name .Values.generator.name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Create initContainers for downloading plugins ext plugin-ext
*/}}
{{- define "deployment.pluginInitContainers" -}}
{{- if .plugins }}
- name: get-plugins
  image: 'alpine'
  command: ['sh', '-c', "mkdir -p /tmp/plugins && cd /tmp/plugins {{- range $url := .plugins -}}
    {{ printf " && ( rm "}} {{regexFind "[^/]+$" $url}} {{ printf " 2>/dev/null || true ) && wget %s" $url }}
  {{- end -}}"]
  securityContext:
    runAsUser: 1001
    runAsNonRoot: true
  volumeMounts:
    - name: graviteeio-apim-plugins
      mountPath: /tmp/plugins
{{- end }}
{{- range $key, $url := .extPlugins }}
- name: get-{{ $key }}-ext
  image: 'alpine'
  command: ['sh', '-c', "mkdir -p /tmp/plugins-ext && cd /tmp/plugins-ext && ( rm {{regexFind "[^/]+$" $url}} || true ) && wget {{ $url }}"]
  securityContext:
    runAsUser: 1001
    runAsNonRoot: true
  volumeMounts:
    - name: graviteeio-apim-{{ $key }}-ext
      mountPath: /tmp/plugins-ext
{{- end }}
{{- end -}}

{{/*
Create volumeMounts for plugins
*/}}
{{- define "deployment.pluginVolumeMounts" -}}
{{- if or .plugins .extPlugins }}
- name: graviteeio-apim-plugins
  mountPath: /opt/{{ .appName }}/plugins-ext
{{- end }}
{{- $appName := .appName -}}
{{- range $key, $_ := .extPlugins }}
- name: graviteeio-apim-{{ $key }}-ext
  mountPath: /opt/{{ $appName }}/plugins-ext/ext/{{ $key }}
{{- end }}
{{- end -}}

{{/*
Create volumes for plugins
*/}}
{{- define "deployment.pluginVolumes" -}}
{{- if or .plugins .extPlugins }}
- name: graviteeio-apim-plugins
  emptyDir: {}
{{- end }}
{{- range $key, $_ := .extPlugins }}
- name: graviteeio-apim-{{ $key }}-ext
  emptyDir: {}
{{- end }}
{{- end -}}

{{/*
Use the fullname if the serviceAccount value is not set
*/}}
{{- define "cockpit.serviceAccount" -}}
{{- if or (not .Values.cockpit.managedServiceAccount) (and .Values.cockpit.managedServiceAccount .Values.cockpit.serviceAccount) }}
{{- .Values.cockpit.serviceAccount -}}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}


{{/*
Return the target Kubernetes version
*/}}
{{- define "common.capabilities.kubeVersion" -}}
{{- if .Values.global }}
    {{- if .Values.global.kubeVersion }}
    {{- .Values.global.kubeVersion -}}
    {{- else }}
    {{- default .Capabilities.KubeVersion.Version .Values.kubeVersion -}}
    {{- end -}}
{{- else }}
{{- default .Capabilities.KubeVersion.Version .Values.kubeVersion -}}
{{- end -}}
{{- end -}}

{{/*
Return the appropriate apiVersion for poddisruptionbudget.
*/}}
{{- define "common.capabilities.policy.apiVersion" -}}
{{- if semverCompare "<1.21-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "policy/v1beta1" -}}
{{- else -}}
{{- print "policy/v1" -}}
{{- end -}}
{{- end -}}

{{/*
Return the appropriate apiVersion for ingress.
*/}}
{{- define "common.capabilities.ingress.apiVersion" -}}
{{- if semverCompare "<1.14-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "extensions/v1beta1" -}}
{{- else if semverCompare "<1.19-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "networking.k8s.io/v1beta1" -}}
{{- else -}}
{{- print "networking.k8s.io/v1" -}}
{{- end }}
{{- end -}}

{{/*
Returns true if the ingressClassname field is supported
Usage:
{{ include "common.ingress.supportsIngressClassname" . }}
*/}}
{{- define "common.ingress.supportsIngressClassname" -}}
{{- if semverCompare "<1.18-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "false" -}}
{{- else -}}
{{- print "true" -}}
{{- end -}}
{{- end -}}

{{/*
Renders the annotations for an ingress
Usage:
{{ include "common.ingress.annotations.render" ( dict "annotations" .Values.path.to.the.Value "ingressClassName" .Values.path.to.the.Value "context" $) }}
*/}}
{{- define "common.ingress.annotations.render" -}}
{{- range $key, $value := .annotations }}
{{- if or ( ne $key "kubernetes.io/ingress.class" ) ( not ( and ( $.ingressClassName ) ( include "common.ingress.supportsIngressClassname" $.context ))) }}
{{ $key }}: {{ $value | quote }}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Returns true if the appProtocol field is supported
Usage:
{{ include "common.service.supportsAppProtocol" . }}
*/}}
{{- define "common.service.supportsAppProtocol" -}}
{{- if semverCompare "<1.18-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "false" -}}
{{- else -}}
{{- print "true" -}}
{{- end -}}
{{- end -}}

Return the appropriate apiVersion for pod autoscaling.
*/}}
{{- define "common.capabilities.autoscaling.apiVersion" -}}
{{- if semverCompare "<1.12-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "autoscaling/v2beta1" -}}
{{- else if semverCompare "<1.23-0" (include "common.capabilities.kubeVersion" .) -}}
{{- print "autoscaling/v2beta2" -}}
{{- else -}}
{{- print "autoscaling/v2" -}}
{{- end }}
{{- end -}}

{{/* Define default API affinity */}}
{{- define "api.default.affinity" -}}
podAntiAffinity:
  preferredDuringSchedulingIgnoredDuringExecution:
  - weight: 100
    podAffinityTerm:
      labelSelector:
        matchExpressions:
        - key: app.kubernetes.io/name
          operator: In
          values:
            - {{ template "gravitee.name" . }}
        - key: app.kubernetes.io/component
          operator: In
          values:
            - {{ .Values.api.name }}
      topologyKey: "kubernetes.io/hostname"
{{- end }}

{{/* Define default UI affinity */}}
{{- define "ui.default.affinity" -}}
podAntiAffinity:
  preferredDuringSchedulingIgnoredDuringExecution:
  - weight: 100
    podAffinityTerm:
      labelSelector:
        matchExpressions:
        - key: app.kubernetes.io/name
          operator: In
          values:
            - {{ template "gravitee.name" . }}
        - key: app.kubernetes.io/component
          operator: In
          values:
            - {{ .Values.ui.name }}
      topologyKey: "kubernetes.io/hostname"
{{- end }}

{{/* Define default Generator affinity */}}
{{- define "generator.default.affinity" -}}
podAntiAffinity:
  preferredDuringSchedulingIgnoredDuringExecution:
  - weight: 100
    podAffinityTerm:
      labelSelector:
        matchExpressions:
        - key: app.kubernetes.io/name
          operator: In
          values:
            - {{ template "gravitee.name" . }}
        - key: app.kubernetes.io/component
          operator: In
          values:
            - {{ .Values.generator.name }}
      topologyKey: "kubernetes.io/hostname"
{{- end }}

{{/*
Returns true if an extraVolumes named config is defined
Usage:
{{ include "gateway.externalConfig" . }}
*/}}
{{- define "gateway.externalConfig" -}}
{{- if hasKey .Values.gateway "extraVolumes" }}
{{- if contains "- name: config" .Values.gateway.extraVolumes  }}
{{- print "true" -}}
{{- end }}
{{- end }}
{{- end }}

{{/*
Returns true if an extraVolumes named config is defined
Usage:
{{ include "api.externalConfig" . }}
*/}}
{{- define "api.externalConfig" -}}
{{- if hasKey .Values.api "extraVolumes" }}
{{- if contains "- name: config" .Values.api.extraVolumes  }}
{{- print "true" -}}
{{- end }}
{{- end }}
{{- end }}

{{/*
Returns true if an extraVolumes named config is defined
Usage:
{{ include "ui.externalConfig" . }}
*/}}
{{- define "ui.externalConfig" -}}
{{- if hasKey .Values.ui "extraVolumes" }}
{{- if contains "- name: config" .Values.ui.extraVolumes  }}
{{- print "true" -}}
{{- end }}
{{- end }}
{{- end }}

{{/*
Returns true if an extraVolumes named config is defined
Usage:
{{ include "generator.externalConfig" . }}
*/}}
{{- define "generator.externalConfig" -}}
{{- if hasKey .Values.generator "extraVolumes" }}
{{- if contains "- name: config" .Values.generator.extraVolumes  }}
{{- print "true" -}}
{{- end }}
{{- end }}
{{- end }}

{{/*
Fails the rendering when the API secrets come from nowhere, or from both api.existingSecret and api.env.
Skipped when the configuration is external or api.deployment.envFrom is set, as both may carry them.
*/}}
{{- define "api.secretsCheck" -}}
{{- if not (or (include "api.externalConfig" .) .Values.api.deployment.envFrom) -}}
{{- $names := list -}}
{{- range (.Values.api.env | default .Values.api.deployment.extraEnvs) -}}
{{- $names = append $names .name -}}
{{- end -}}
{{- $hasJwt := has "gravitee_jwt_secret" $names -}}
{{- $hasCertificates := has "gravitee_certificates_secret" $names -}}
{{- $inEnv := and $hasJwt $hasCertificates -}}
{{- $anyInEnv := or $hasJwt $hasCertificates -}}
{{- if and .Values.api.existingSecret $anyInEnv -}}
{{- fail "set the API secrets with api.existingSecret or api.env, not both" -}}
{{- else if not (or .Values.api.existingSecret $inEnv) -}}
{{- fail "api.existingSecret is required: the name of a Secret with the keys jwt_secret and certificates_secret" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Environment variables read from the existing Secret, when api.existingSecret is set
*/}}
{{- define "api.secretsEnv" -}}
{{- if .Values.api.existingSecret -}}
- name: gravitee_jwt_secret
  valueFrom:
    secretKeyRef:
      name: {{ .Values.api.existingSecret | quote }}
      key: jwt_secret
- name: gravitee_certificates_secret
  valueFrom:
    secretKeyRef:
      name: {{ .Values.api.existingSecret | quote }}
      key: certificates_secret
{{- end -}}
{{- end -}}
