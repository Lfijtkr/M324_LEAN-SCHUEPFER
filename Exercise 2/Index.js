const sum = (a, b) => {
  return a + b
}
module.exports = { sum }

if (require.main === module) {
  console.log(`1 + 2 = ${sum(1, 2)}`)
  setInterval(() => {}, 60_000)
}
