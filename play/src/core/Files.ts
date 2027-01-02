/** The folder of the app, as `Shelf` needs it. Every promise fails if the system does. */
export interface Files {
    /** Undefined: there is no such file. */
    read(name: string): Promise<string | undefined>
    /** Whole or not at all: until the new file is on the disk, the old one stays. */
    write(name: string, text: string): Promise<void>
    list(): Promise<string[]>
    /** Renames a file to a name that is free. */
    setAside(name: string): Promise<void>
}

/** What `Shell` in `src/shell.ts` offers of it. */
export interface ShellFiles {
    read(name: string): Promise<string | null>
    write(name: string, text: string): Promise<void>
    list(): Promise<string[]>
    setAside(name: string): Promise<string | null>
}
export const filesOf = (shell: ShellFiles): Files => ({
    read: async name => await shell.read(name) ?? undefined,
    write: (name, text) => shell.write(name, text),
    list: () => shell.list(),
    setAside: async name => { await shell.setAside(name) },
})
