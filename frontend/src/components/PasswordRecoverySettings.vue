<script setup lang="ts">
import { ref } from 'vue'
import { authApi } from '@/api'
import { errMsg } from '@/api/http'

const currentPassword = ref('')
const code = ref('')
const codeInput = ref<HTMLInputElement | null>(null)
const error = ref('')
const loading = ref(false)

async function generate() {
  loading.value = true
  error.value = ''
  try {
    const result = await authApi.generateRecoveryCode(currentPassword.value)
    currentPassword.value = ''
    code.value = result.recoveryCode
  } catch (reason) {
    error.value = errMsg(reason)
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <section class="card recovery-settings">
    <h2>密码恢复码</h2>
    <p>提前保存恢复码，忘记密码时可用它重设。恢复码仅显示一次，生成新码会使旧码失效。</p>
    <form class="recovery-settings__form" @submit.prevent="generate">
      <label>
        当前密码
        <input v-model="currentPassword" class="input" type="password" autocomplete="current-password"
          maxlength="64" required />
      </label>
      <button class="btn btn--primary" type="submit" :disabled="loading">
        {{ loading ? '正在生成…' : '生成新恢复码' }}
      </button>
    </form>
    <p v-if="error" class="recovery-settings__error" role="alert">{{ error }}</p>
    <div v-if="code" class="recovery-settings__result">
      <p role="status">已生成恢复码，请保存到安全的地方。</p>
      <label>
        恢复码
        <input ref="codeInput" class="input" :value="code" type="text" readonly
          autocomplete="off" spellcheck="false" />
      </label>
      <button class="btn btn--ghost" type="button" @click="codeInput?.select()">选中恢复码</button>
    </div>
  </section>
</template>

<style scoped>
.recovery-settings { padding: 22px; }
.recovery-settings h2 { margin: 0 0 4px; }
.recovery-settings p { margin: 0 0 12px; }
.recovery-settings__form,
.recovery-settings__result { display: flex; flex-wrap: wrap; align-items: end; gap: 10px 14px; }
.recovery-settings__result { margin-top: 16px; }
.recovery-settings__result p { flex-basis: 100%; margin-bottom: 0; }
.recovery-settings label { display: grid; gap: 5px; flex: 1 1 240px; max-width: 340px; }
.recovery-settings input { min-width: 0; }
.recovery-settings__result input { font-family: var(--font-mono, monospace); }
.recovery-settings .recovery-settings__error { margin: 12px 0 0; color: var(--c-coral-deep); }
</style>
