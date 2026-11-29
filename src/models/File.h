#pragma once

#include <QFileInfo>
#include <QString>

struct File
{
    QString path;
    QString name;
    bool isDir = false;

    static File fromInfo(const QFileInfo &fi)
    {
        return { fi.absoluteFilePath(), fi.fileName(), fi.isDir() };
    }

    bool operator==(const File &) const = default;
};
