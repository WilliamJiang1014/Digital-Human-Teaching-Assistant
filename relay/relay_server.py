import socket
import threading

clients = []

def handle_client(client_socket):
    while True:
        try:
            data = client_socket.recv(1024)
            if not data:
                break
            # 转发给其他所有客户端
            for c in clients:
                if c != client_socket:
                    c.sendall(data)
        except:
            break
    clients.remove(client_socket)
    client_socket.close()

server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.bind(("127.0.0.1", 9999))  # Local demonstration only
server.listen(5)
print("中转服务器已启动，监听端口 9999")

while True:
    client_socket, addr = server.accept()
    clients.append(client_socket)
    print(f"新连接：{addr}")
    threading.Thread(target=handle_client, args=(client_socket,), daemon=True).start()