// Public examples share the same starting numbers as the first two checks.
export const feedExamples = [[4, 7], [9, 0]]
export const feedGoal = ([first, second]) => [first + 3, second]

export function feedRows(index, actual) {
  const start = feedExamples[index]
  return feedGoal(start).map((expected, i) => ({
    label: index === 0 ? ['Пух', 'Мая'][i] : ['Первый', 'Второй'][i],
    before: start[i], expected, actual: actual[i], matches: actual[i] === expected
  }))
}
