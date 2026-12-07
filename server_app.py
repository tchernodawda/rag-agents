from fastapi import FastAPI
from langchain_nvidia_ai_endpoints import ChatNVIDIA, NVIDIAEmbeddings
from langserve import add_routes

from langchain_core.output_parsers import StrOutputParser
from langchain_core.prompts import ChatPromptTemplate
from langchain_core.runnables import RunnableLambda
from langchain_community.vectorstores import FAISS

embedder = NVIDIAEmbeddings(
    model="course/embedding",
    base_url="http://llm_client:9000/v1",
)

instruct_llm = ChatNVIDIA(
    model="nvidia/nemotron-3.5-lightning-30b-a3b",
    model_kwargs={"chat_template_kwargs": {"enable_thinking": False}},
)

## --- Vector store (celui construit dans les notebooks précédents) ---
docstore = FAISS.load_local(
    "docstore_index", embedder, allow_dangerous_deserialization=True
)
retriever = docstore.as_retriever(search_kwargs={"k": 5})

## --- Prompt du générateur ---
rag_prompt = ChatPromptTemplate.from_messages([
    ("system",
     "You are a helpful document chatbot. Answer the user's question using ONLY "
     "the retrieved context below. If the context does not contain the answer, "
     "say you don't know instead of guessing. Be concise and factual.\n\n"
     "Retrieved context:\n{context}"),
    ("user", "{input}"),
])

generator_chain = rag_prompt | instruct_llm | StrOutputParser()

app = FastAPI(
    title="LangChain Server",
    version="1.0",
    description="A simple api server using Langchain's Runnable interfaces",
)

add_routes(app, instruct_llm, path="/basic_chat")

add_routes(app, generator_chain, path="/generator")

add_routes(app, retriever, path="/retriever")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=9012)
