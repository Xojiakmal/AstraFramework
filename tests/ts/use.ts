// Tipi to'g'ri chaqiruvlar jonli serverda ishlaydi, noto'g'rilari kompilyatsiyadan o'tmaydi.
import { ApiError, connect, type Edit, type Item } from "./client.ts";

const api = connect({ url: process.argv[2] + "/", token: async () => "kalit" });
const same = (a: unknown, b: unknown) => {
  if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${JSON.stringify(a)} != ${JSON.stringify(b)}`);
};

const item: Item = await api("GET /items/:id", { params: { id: 7 } });
same(item, { id: 7, level: "hard", tags: ["a"], extra: { x: 1 }, due: null, any: { k: [1] } });
same(await api("GET /find", { query: { q: "a b&c=d+ў" } }), { q: "a b&c=d+ў", page: 1 });
same(await api("GET /find", { query: { q: "", page: 3 } }), { q: "", page: 3 });
const edit: Edit = await api("POST /items", { body: { level: "easy", title: "T" } });
same(edit, { level: "easy", due: null, title: "T" });
const tree = await api("POST /tree", { body: { name: "a", kids: [{ name: "b", kids: [] }] } });
same(tree.kids[0]?.note, null);
same(await api("GET /record"), null);
same(await api("GET /files/:name/*rest", { params: { name: "a/b?", rest: "c d/e" } }), ["a/b?", "c d/e", "Bearer kalit"]);
same(await api("DELETE /items/:id", { params: { id: 1 } }), null);

const fail = async (run: () => Promise<unknown>) => {
  try {
    await run();
  } catch (e) {
    if (e instanceof ApiError) return e;
    throw e;
  }
  throw new Error("xato bo'lishi kerak edi");
};
const taken = await fail(() => api("POST /items", { body: { level: "easy", title: "" } }));
same([taken.status, taken.message], [409, "nomi yo'q"]);

export const wrong = () => {
  // @ts-expect-error bunday yo'l yo'q
  void api("GET /yoq");
  // @ts-expect-error parametr berilmagan
  void api("GET /items/:id");
  // @ts-expect-error parametr nomi boshqa
  void api("GET /items/:id", { params: { nom: 1 } });
  // @ts-expect-error majburiy so'rov maydoni yo'q
  void api("GET /find", { query: { page: 1 } });
  // @ts-expect-error enum'da bunday qiymat yo'q
  void api("POST /items", { body: { level: "orta", title: "T" } });
  // @ts-expect-error ortiqcha maydon
  void api("POST /items", { body: { level: "easy", title: "T", id: 1 } });
  // @ts-expect-error `null` bo'lishi mumkin
  void item.due.length;
};
console.log("+ ts");
