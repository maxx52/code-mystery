// Validate the lesson's limited grammar without evaluating user code.
export const stages=[
 {title:'Собери огоньки',description:'Создай переменную lights и сохрани в массиве два текста: "синий" и "золотой" — именно в этом порядке.',hint:'Массив записывают в квадратных скобках, а текстовые значения — в кавычках. Между значениями нужна запятая.',success:'Два огонька оказались в шкатулке.'},
 {title:'Найди первый огонёк',description:'Представь, что массив lights уже создан. Создай переменную first и сохрани в неё первый элемент массива.',hint:'Обращение к элементу записывают после имени массива в квадратных скобках. Вспомни, с какого номера начинается счёт.',success:'Первый огонёк найден!'},
 {title:'Замени второй огонёк',description:'Массив lights уже существует. Замени его второй элемент текстом "зелёный".',hint:'Для изменения элемента обратись к нему по номеру, затем присвой новый текст.',success:'Второй огонёк стал зелёным!'}
]
export function validateArray(index,code){
 if(typeof code!=='string'||code.length>2000)return false
 const s=code.replace(/\/\/[^\n]*/g,'').trim()
 const patterns=[/^(?:let|const)\s+lights\s*=\s*\[\s*(["'])синий\1\s*,\s*(["'])золотой\2\s*\]\s*;?$/u,/^(?:let|const)\s+first\s*=\s*lights\s*\[\s*0\s*\]\s*;?$/, /^lights\s*\[\s*1\s*\]\s*=\s*(["'])зелёный\1\s*;?$/u]
 return !!patterns[index]?.test(s)
}
