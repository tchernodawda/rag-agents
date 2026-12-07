# Building RAG Agents with LLMs (NVIDIA DLI)

My work on the NVIDIA Deep Learning Institute course **Building RAG Agents with LLMs**. Certification earned in December 2026.

## Course topics
- Microservices and the lab environment (Docker, JupyterLab)
- LLMs and NVIDIA AI Foundation endpoints
- LangChain fundamentals and stateful chains
- Document processing and embeddings
- Vector stores (FAISS) and retrieval
- Guardrails (custom input rails)
- RAG evaluation with LLM-as-a-judge
- Serving with FastAPI and LangServe

## Final assessment implementation
[`server_app.py`](./server_app.py) exposes three routes on port 9012:
- `/basic_chat`: direct chat with the LLM
- `/retriever`: FAISS retriever that returns documents
- `/generator`: RAG prompt grounded in the retrieved context, followed by the LLM

## Stack
Python · LangChain · FAISS · FastAPI · LangServe · Gradio · NVIDIA AI Endpoints

## Note
This repository only contains my own work. The course material (slides, solutions, teaching content) belongs to NVIDIA and is available on the DLI platform: https://learn.nvidia.com

## License
Original code in this repository is released under the [MIT License](./LICENSE).
Course materials remain the property of NVIDIA and are not covered by this license.