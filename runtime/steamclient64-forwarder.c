#define WIN32_LEAN_AND_MEAN
#include <windows.h>

typedef void *(__cdecl *create_interface_fn)(const char *, int *);

__declspec(dllexport)
void *__cdecl CreateInterface(const char *name, int *return_code)
{
    static HMODULE module;
    static create_interface_fn create_interface;

    if (!module)
        module = LoadLibraryA("lsteamclient.dll");
    if (!module)
        return NULL;

    if (!create_interface)
    {
        union
        {
            FARPROC raw;
            create_interface_fn typed;
        } loaded;
        loaded.raw = GetProcAddress(module, "CreateInterface");
        create_interface = loaded.typed;
    }
    if (!create_interface)
        return NULL;

    return create_interface(name, return_code);
}
