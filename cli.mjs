#!/usr/bin/env node
// Interactive menu for the sway-tokyo-night helper scripts.
// Run with: npm install && node cli.mjs  (or: npm run menu)

import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { select, Separator } from '@inquirer/prompts';

const repoRoot = dirname(fileURLToPath(import.meta.url));

const sections = [
    {
        title: 'Install',
        commands: [
            {
                name: 'Install packages and config files',
                description: 'Use for first-time setup: installs the required packages and copies the config files.',
                script: 'install.sh',
                args: [],
            },
        ],
    },
    {
        title: 'Sway sessions (GDM)',
        commands: [
            {
                name: 'Register Sway (integrated GPU) session',
                description: 'Use when the machine has an integrated GPU: runs Sway on the integrated GPU.',
                script: 'setup-integrated-session.sh',
                args: [],
            },
            {
                name: 'Register Sway (unsupported GPU) session',
                description: 'Use for an external GPU (possibly unsupported), e.g. a desktop with only one: runs Sway with --unsupported-gpu.',
                script: 'setup-unsupported-session.sh',
                args: [],
            },
            {
                name: 'Remove generated Sway session entries',
                description: 'Use to clean up: removes the generated Sway session entries from the login screen.',
                script: 'remove-sessions.sh',
                args: [],
            },
        ],
    },
    {
        title: 'Sway layout',
        commands: [
            {
                name: 'Apply layout.json (workspaces, icons, missing apps)',
                description: 'Use after editing layout.json: updates workspaces and icons and starts missing apps.',
                script: 'config/sway/apply-layout.sh',
                args: [],
            },
            {
                name: 'Apply layout.json and launch all configured apps',
                description: 'Use to start everything: launches all configured apps, like at login.',
                script: 'config/sway/apply-layout.sh',
                args: ['--all', '--wait'],
            },
        ],
    },
];

function buildChoices() {
    const choices = [];

    for (const section of sections) {
        choices.push(new Separator(`── ${section.title} ──`));
        for (const command of section.commands) {
            choices.push({
                name: command.name,
                description: command.description,
                value: { action: 'run', ...command },
            });
        }
    }

    choices.push(new Separator('──'));
    choices.push({
        name: 'Exit',
        description: 'Use to close the menu.',
        value: { action: 'exit' },
    });

    return choices;
}

function runCommand(command) {
    const scriptPath = join(repoRoot, command.script);

    if (!existsSync(scriptPath)) {
        console.error(`\nScript not found: ${scriptPath}`);
        return;
    }

    console.log(`\n▶ ${command.name}\n`);

    const result = spawnSync(scriptPath, command.args, {
        cwd: repoRoot,
        stdio: 'inherit',
    });

    if (result.error) {
        console.error(`\nFailed to run ${command.script}: ${result.error.message}`);
    } else if (result.signal) {
        console.log(`\nStopped by ${result.signal}`);
    } else if (result.status === 0) {
        console.log('\n✔ Finished successfully');
    } else {
        console.log(`\n✖ Exited with status ${result.status}`);
    }
}

async function main() {
    while (true) {
        let choice;

        try {
            choice = await select({
                message: 'sway-tokyo-night',
                choices: buildChoices(),
                pageSize: 15,
            });
        } catch (error) {
            if (error?.name === 'ExitPromptError') {
                console.log('');
                return;
            }
            throw error;
        }

        if (choice.action === 'exit') {
            return;
        }

        runCommand(choice);
    }
}

await main();
