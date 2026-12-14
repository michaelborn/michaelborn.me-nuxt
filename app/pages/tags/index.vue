<script setup lang="ts">
const { data: posts } = await allPosts()
const tagCounts = computed(() => {
  const counts = new Map<string, number>()
  for (const post of posts.value ?? []) {
    for (const tag of post.tags) counts.set(tag, (counts.get(tag) ?? 0) + 1)
  }
  return counts
})
const tags = computed(() =>
  [...tagCounts.value.entries()]
    .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    .map(([tag]) => tag),
)
const countFor = (tag: string) => tagCounts.value.get(tag) ?? 0
usePageSeo({ title: 'Tags', description: 'Browse articles by topic on michaelborn.me.' })
</script>

<template>
  <div>
    <AppHeader class="mb-16" title="Tags" description="Browse articles by topic." />
    <ul class="space-y-4">
      <li v-for="tag in tags" :key="tag" class="flex items-baseline gap-2">
        <NuxtLink
          :to="`/tags/${tag}/`"
          class="font-medium text-gray-800 transition hover:text-primary-600 dark:text-gray-200 dark:hover:text-primary-400"
        >{{ tag }}</NuxtLink>
        <span class="text-sm text-gray-400 dark:text-gray-500">({{ countFor(tag) }})</span>
      </li>
    </ul>
  </div>
</template>
